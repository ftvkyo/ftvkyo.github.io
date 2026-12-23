"""Run a command that needs the diagrams in posts drawn, such as `hugo server`.

Hugo cannot run typst, but it can fetch: until the command ends, a server on
localhost answers each typst document with an SVG, or with typst's errors.
"""

import os
import signal
import subprocess
import sys
import tempfile
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

LIBRARY = Path(__file__).resolve().parent / "assets/diagram"


class Typst(BaseHTTPRequestHandler):
    def do_POST(self):
        document = self.rfile.read(int(self.headers["Content-Length"]))
        typst = subprocess.run(
            ["typst", "compile", "--format", "svg", "-", "-"],
            cwd=LIBRARY, input=document, capture_output=True,
        )
        drawn = typst.returncode == 0

        # The status is 200 either way: Hugo drops the body of any other
        self.send_response(200)
        self.send_header("Content-Type", "image/svg+xml" if drawn else "text/plain")
        self.end_headers()
        self.wfile.write(typst.stdout if drawn else typst.stderr)

    def log_message(self, *args):
        pass


server = ThreadingHTTPServer(("127.0.0.1", 0), Typst)
threading.Thread(target=server.serve_forever, daemon=True).start()

# Ctrl+C reaches the command too, which decides when to stop
signal.signal(signal.SIGINT, lambda *_: None)

# Hugo keeps what it fetched: a new cache each time, so that no drawing
# outlives an update of typst or the fonts
with tempfile.TemporaryDirectory() as cache:
    url = f"http://127.0.0.1:{server.server_port}/"
    command = subprocess.run(sys.argv[1:], env=os.environ | {
        "HUGO_CACHEDIR": cache,
        "HUGO_PARAMS_DIAGRAMS": url,
        "HUGO_SECURITY_HTTP_URLS": f"^{url}$",
    })

sys.exit(command.returncode)
