"""Serve a release over loopback using its configured GitHub Pages base path."""

import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import re
from urllib.parse import urlsplit


class PagesHandler(SimpleHTTPRequestHandler):
    extensions_map = {**SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm"}

    def __init__(self, *args, directory, base_path, **kwargs):
        self.base_path = base_path
        super().__init__(*args, directory=directory, **kwargs)

    def send_head(self):
        url = urlsplit(self.path)
        if url.path == self.base_path.rstrip("/"):
            self.send_response(308)
            self.send_header("Location", self.base_path)
            self.end_headers()
            return None
        if not url.path.startswith(self.base_path):
            self.send_error(404)
            return None
        self.path = url.path[len(self.base_path) - 1:]
        return super().send_head()

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=8080)
    parser.add_argument("--directory", type=Path, default=Path("build/web"))
    args = parser.parse_args()
    index = args.directory / "index.html"
    if not index.is_file():
        parser.error("Build the release first with python tool/build_web.py.")
    base = re.search(r'<base href="([^"]+)"', index.read_text(encoding="utf-8"))
    if base is None:
        parser.error("The build's index.html has no base path.")
    handler = partial(PagesHandler, directory=args.directory, base_path=base.group(1))
    with ThreadingHTTPServer(("127.0.0.1", args.port), handler) as server:
        print(f"Plate Notes is at http://localhost:{args.port}{base.group(1)}", flush=True)
        server.serve_forever()


if __name__ == "__main__":
    main()
