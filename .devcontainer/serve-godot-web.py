#!/usr/bin/env python3
"""Minimal HTTP server with COOP/COEP headers for testing Godot 4 Web exports."""

import functools
import http.server
import os
import socketserver
import sys


class CoopCoepHandler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


def main():
    directory = sys.argv[1] if len(sys.argv) > 1 else "."
    port = int(sys.argv[2]) if len(sys.argv) > 2 else 8060
    directory = os.path.abspath(directory)

    if not os.path.isdir(directory):
        print(f"Error: directory does not exist: {directory}", file=sys.stderr)
        sys.exit(1)

    handler = functools.partial(CoopCoepHandler, directory=directory)
    socketserver.TCPServer.allow_reuse_address = True
    with socketserver.TCPServer(("0.0.0.0", port), handler) as httpd:
        print(f"Serving Godot Web export from {directory} at http://0.0.0.0:{port}")
        print("Headers: Cross-Origin-Opener-Policy=same-origin, Cross-Origin-Embedder-Policy=require-corp")
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
