"""Run Hugo with the diagrams in posts drawn: `diagrams.py hugo server`.

Hugo cannot run typst, but it can fetch: until the command ends, a server on
localhost answers each typst document with an SVG, or with typst's errors.

`hugo server` also gets started again after a mistake that it does not survive.
"""

import argparse
import html
import json
import os
import re
import secrets
import signal
import subprocess
import sys
import tempfile
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

LIBRARY = Path(__file__).resolve().parent / "assets/diagram"


class Handler(BaseHTTPRequestHandler):
    def answer(self, status, kind, body):
        self.send_response(status)
        self.send_header("Content-Type", kind)
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


def serve(port, handler):
    server = ThreadingHTTPServer(("127.0.0.1", port), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server


##############
## Diagrams ##
##############

class Typst(Handler):
    def do_POST(self):
        document = self.rfile.read(int(self.headers["Content-Length"]))
        typst = subprocess.run(
            ["typst", "compile", "--format", "svg", "--input", f"lang={self.headers['X-Language']}", "-", "-"],
            cwd=LIBRARY, input=document, capture_output=True,
        )
        # The status is 200 either way: Hugo drops the body of any other
        if typst.returncode == 0:
            self.answer(200, "image/svg+xml", typst.stdout)
        else:
            self.answer(200, "text/plain", typst.stderr)


###########
## Emacs ##
###########

class Editor(Handler):
    """Opens a file of `content/` at the line that has the most words of a text.
    Other web pages can ask too, but know no token and cannot change their Origin."""
    token = secrets.token_urlsafe()

    def do_POST(self):
        name, text = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        content = Path("content").resolve()
        file = (content / name).resolve()
        host = urlsplit(self.headers["Origin"]).hostname
        if self.path != f"/{self.token}" or host not in ("localhost", "127.0.0.1") \
                or not file.is_relative_to(content) or not file.is_file():
            return self.answer(403, "text/plain", b"")

        words = set(re.findall(r"\w+", text))
        found = [len(words.intersection(re.findall(r"\w+", line))) for line in file.open()]
        line = found.index(max(found)) + 1
        try:
            emacs = subprocess.run(["emacsclient", "-n", f"+{line}", file], capture_output=True)
            self.answer(200, "text/plain", emacs.stderr if emacs.returncode else b"")
        except FileNotFoundError:
            self.answer(200, "text/plain", b"There is no emacsclient")

    def end_headers(self):
        self.send_header("Access-Control-Allow-Origin", self.headers["Origin"])
        super().end_headers()


#################
## hugo server ##
#################

# In place of the site while Hugo does not run: loads again once there is something new
MISTAKE = """<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="utf-8">
        <title>A mistake stops Hugo</title>
        <style>
            body { margin: 2em; color: #f2f2f2; background: #0d0b0f; }
            pre { white-space: pre-wrap; overflow-wrap: anywhere; }
        </style>
    </head>
    <body>
        <h1>A mistake stops Hugo</h1>
        <pre class="error">%s</pre>
        <code class="filename">%s</code>
        <pre>%s</pre>
        <script>
            const load = async () => (await fetch("")).text();
            const shown = load();
            setInterval(async () => await load() !== await shown && location.reload(), 500);
        </script>
    </body>
</html>
"""


def mistake(errors):
    """The page for what Hugo said, with the lines around the first place it named"""
    place = re.search(r'"([^"\s]+):(\d+):\d+"', errors)
    around = ""
    if place and Path(place[1]).is_file():
        middle = int(place[2])
        for number, line in enumerate(Path(place[1]).read_text().splitlines(), 1):
            if abs(number - middle) <= 2:
                around += f"{'>' if number == middle else ' '} {number:3}  {line}\n"
    parts = (errors, place[0].strip('"') if place else "", around)
    return (MISTAKE % tuple(map(html.escape, parts))).encode()


def files():
    """What the site is made of, to notice a change"""
    paths = [Path("config.toml")]
    for directory in ("assets", "content", "layouts", "static"):
        paths += Path(directory).rglob("*")
    try:
        return {(path, path.stat().st_mtime_ns) for path in paths if path.is_file()}
    except FileNotFoundError:
        return None  # gone since it was listed


def run_server(command, env, stopped):
    """Hugo gives up on a mistake when it starts, and 0.170 crashes at the change
    after one in front matter or in a shortcode: stop it then, and start it again
    after the next change, with the mistake shown in the meantime."""
    options = argparse.ArgumentParser(add_help=False, allow_abbrev=False)
    options.add_argument("-p", "--port", type=int, default=1313)
    port = options.parse_known_args(command)[0].port

    while True:
        before = files()
        hugo = subprocess.Popen(command, env=env, stderr=subprocess.PIPE, text=True)
        errors = ""
        for line in hugo.stderr:
            print(line, end="", file=sys.stderr)
            if line.startswith("ERROR Rebuild failed: assemble"):
                hugo.kill()
                before = files()
                errors = ""
            errors += line
        if hugo.wait() == 0 or stopped.is_set():
            return hugo.returncode

        class Mistake(Handler):
            def do_GET(self):
                self.answer(500, "text/html", mistake(errors))

        print("Hugo starts again after the next change", file=sys.stderr)
        page = serve(port, Mistake)
        while files() == before and not stopped.wait(0.3):
            pass
        page.shutdown()
        page.server_close()
        if stopped.is_set():
            return hugo.returncode


# Ctrl+C reaches the command too, which decides when to stop
stopped = threading.Event()
signal.signal(signal.SIGINT, lambda *_: stopped.set())

# Hugo keeps what it fetched: a new cache each time, so that no drawing
# outlives an update of typst or the fonts
with tempfile.TemporaryDirectory() as cache:
    url = f"http://127.0.0.1:{serve(0, Typst).server_port}/"
    command = sys.argv[1:]
    env = os.environ | {
        "HUGO_CACHEDIR": cache,
        "HUGO_PARAMS_DIAGRAMS": url,
        "HUGO_SECURITY_HTTP_URLS": f"^{url}$",
        "HUGO_PARAMS_EDITOR": f"http://127.0.0.1:{serve(0, Editor).server_port}/{Editor.token}",
    }
    if "server" in command:
        status = run_server(command, env, stopped)
    else:
        status = subprocess.run(command, env=env).returncode

sys.exit(status)
