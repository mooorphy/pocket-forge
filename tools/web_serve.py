"""make web-run: serves dist/web/ on 127.0.0.1 with the headers love.js needs.

Usage: python3 tools/web_serve.py <dir> <port>. The headers match the
.htaccess that tools/web.sh writes.
"""

import functools
import http.server
import sys

HEADERS = {
    "Cross-Origin-Opener-Policy": "same-origin",
    "Cross-Origin-Embedder-Policy": "require-corp",
    "Content-Security-Policy": (
        "default-src 'self'; script-src 'self' 'unsafe-eval'; style-src 'self'; "
        "img-src 'self' data:; connect-src 'self'; object-src 'none'; base-uri 'self'"
    ),
    "Cache-Control": "no-store",
}


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm"}

    def end_headers(self):
        for name, value in HEADERS.items():
            self.send_header(name, value)
        super().end_headers()


def main():
    root, port = sys.argv[1], int(sys.argv[2])
    handler = functools.partial(Handler, directory=root)
    with http.server.ThreadingHTTPServer(("127.0.0.1", port), handler) as server:
        print(f"Playing {root} at http://127.0.0.1:{port}/ (Ctrl+C stops)")
        server.serve_forever()


if __name__ == "__main__":
    main()
