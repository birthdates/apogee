#!/usr/bin/env python3
"""Minimal zero-dependency static server for Apogee (sets correct WASM MIME type)."""
import http.server
import os
import socketserver

PORT = int(os.environ.get("PORT", "8080"))
DIR = os.path.dirname(os.path.abspath(__file__))

class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=DIR, **kwargs)
    def guess_type(self, path):
        if path.endswith(".wasm"):
            return "application/wasm"
        return super().guess_type(path)

socketserver.TCPServer.allow_reuse_address = True
with socketserver.TCPServer(("127.0.0.1", PORT), Handler) as httpd:
    print(f"Apogee running at http://127.0.0.1:{PORT}")
    httpd.serve_forever()
