#!/usr/bin/env python3
"""Local lab only: HTTPS same-origin for admin_web + Backend API (WEB-EXT-01/02).

Serves Flutter build/web and reverse-proxies /api /health /swagger to Backend HTTP.
Uses ASP.NET localhost PFX (already trusted via `dotnet dev-certs https --trust`).
Not a substitute for DEP-OPS-03 public staging.
"""

from __future__ import annotations

import argparse
import http.client
import http.server
import os
import ssl
import sys
import tempfile
from pathlib import Path
from urllib.parse import urlsplit


def load_ssl_context(pfx_path: Path, password: str) -> ssl.SSLContext:
    """Load PKCS12 via cryptography (Python 3.12 has no SSLContext.load_pkcs12)."""
    from cryptography.hazmat.primitives.serialization import (
        Encoding,
        NoEncryption,
        PrivateFormat,
        pkcs12,
    )

    raw = pfx_path.read_bytes()
    key, cert, _additional = pkcs12.load_key_and_certificates(
        raw, password.encode("utf-8") if password else None
    )
    if key is None or cert is None:
        raise RuntimeError(f"PFX missing key/cert: {pfx_path}")

    pem_dir = Path(tempfile.mkdtemp(prefix="hisn-https-"))
    key_pem = pem_dir / "key.pem"
    cert_pem = pem_dir / "cert.pem"
    key_pem.write_bytes(
        key.private_bytes(Encoding.PEM, PrivateFormat.TraditionalOpenSSL, NoEncryption())
    )
    cert_pem.write_bytes(cert.public_bytes(Encoding.PEM))

    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.load_cert_chain(certfile=str(cert_pem), keyfile=str(key_pem))
    return ctx


PROXY_PREFIXES = ("/api", "/health", "/swagger", "/openapi")


class SameOriginHandler(http.server.SimpleHTTPRequestHandler):
    api_host: str = "127.0.0.1"
    api_port: int = 5080
    web_root: Path = Path(".")

    def translate_path(self, path: str) -> str:  # noqa: A003
        # Static files only; API handled separately.
        rel = path.split("?", 1)[0].split("#", 1)[0]
        if rel.startswith("/"):
            rel = rel[1:]
        if not rel or rel.endswith("/"):
            rel = (rel + "index.html") if rel else "index.html"
        candidate = (self.web_root / rel).resolve()
        root = self.web_root.resolve()
        if not str(candidate).startswith(str(root)):
            return str(root / "index.html")
        if candidate.is_dir():
            candidate = candidate / "index.html"
        if not candidate.exists() and "." not in Path(rel).name:
            # Flutter SPA fallback
            return str(root / "index.html")
        return str(candidate)

    def do_GET(self) -> None:  # noqa: N802
        if self._is_proxy():
            self._proxy()
            return
        super().do_GET()

    def do_HEAD(self) -> None:  # noqa: N802
        if self._is_proxy():
            self._proxy()
            return
        super().do_HEAD()

    def do_POST(self) -> None:  # noqa: N802
        self._proxy_or_405()

    def do_PUT(self) -> None:  # noqa: N802
        self._proxy_or_405()

    def do_PATCH(self) -> None:  # noqa: N802
        self._proxy_or_405()

    def do_DELETE(self) -> None:  # noqa: N802
        self._proxy_or_405()

    def do_OPTIONS(self) -> None:  # noqa: N802
        if self._is_proxy():
            self._proxy()
            return
        self.send_response(204)
        self.end_headers()

    def _is_proxy(self) -> bool:
        path = urlsplit(self.path).path
        return any(path == p or path.startswith(p + "/") for p in PROXY_PREFIXES)

    def _proxy_or_405(self) -> None:
        if self._is_proxy():
            self._proxy()
            return
        self.send_error(405, "Method Not Allowed")

    def _proxy(self) -> None:
        length = int(self.headers.get("Content-Length", "0") or "0")
        body = self.rfile.read(length) if length > 0 else None
        conn = http.client.HTTPConnection(self.api_host, self.api_port, timeout=60)
        headers = {k: v for k, v in self.headers.items() if k.lower() not in {"host", "content-length"}}
        headers["Host"] = f"{self.api_host}:{self.api_port}"
        # Tell ASP.NET the external scheme so Secure cookies / redirects stay coherent.
        headers["X-Forwarded-Proto"] = "https"
        headers["X-Forwarded-Host"] = self.headers.get("Host", "localhost:8443")
        try:
            conn.request(self.command, self.path, body=body, headers=headers)
            resp = conn.getresponse()
            payload = resp.read()
            self.send_response(resp.status, resp.reason)
            hop_by_hop = {
                "transfer-encoding",
                "connection",
                "keep-alive",
                "proxy-authenticate",
                "proxy-authorization",
                "te",
                "trailers",
                "upgrade",
                "content-encoding",
                "content-length",
            }
            for key, value in resp.getheaders():
                if key.lower() in hop_by_hop:
                    continue
                self.send_header(key, value)
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            if self.command != "HEAD":
                self.wfile.write(payload)
        except Exception as exc:  # noqa: BLE001
            self.send_error(502, f"Upstream error: {exc}")
        finally:
            conn.close()

    def log_message(self, fmt: str, *args) -> None:  # noqa: A003
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--web-root", required=True)
    parser.add_argument("--pfx", required=True)
    parser.add_argument("--pfx-password", default="")
    parser.add_argument("--bind", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8443)
    parser.add_argument("--api-host", default="127.0.0.1")
    parser.add_argument("--api-port", type=int, default=5080)
    args = parser.parse_args()

    web_root = Path(args.web_root).resolve()
    if not (web_root / "index.html").exists():
        print(f"Missing index.html under {web_root}", file=sys.stderr)
        return 2

    SameOriginHandler.web_root = web_root
    SameOriginHandler.api_host = args.api_host
    SameOriginHandler.api_port = args.api_port
    # SimpleHTTPRequestHandler uses cwd for translate_path base via directory= in 3.7+
    os.chdir(web_root)

    ctx = load_ssl_context(Path(args.pfx), args.pfx_password)
    server = http.server.ThreadingHTTPServer((args.bind, args.port), SameOriginHandler)
    server.socket = ctx.wrap_socket(server.socket, server_side=True)
    print(
        f"HTTPS same-origin lab listening on https://{args.bind}:{args.port}/ "
        f"(static={web_root}, api={args.api_host}:{args.api_port})",
        flush=True,
    )
    server.serve_forever()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
