"""Proxy HTTP qui simule un serveur GeoNature qui s'arrête en plein téléversement.

Usage : python3 -I flaky_proxy.py <port_écoute> <url_cible>

Mode, changé par GET /__mode/<mode> (le test sur le téléphone le pilote) :
  pass                              tout passe
  down                              toute requête est coupée
  cut:<METHODE>:<type>:<n>:<quand>  la n-ième requête METHODE (POST, PATCH)
                                    sur <type> (sites_group, site, visit,
                                    observation, observation_detail) coupe le
                                    serveur, qui reste ensuite arrêté :
                                    quand=before : la requête n'arrive pas ;
                                    quand=after  : le serveur l'enregistre mais
                                    la réponse est perdue.
  once:<METHODE>:<type>:<n>:<quand> même chose, mais seule cette requête
                                    échoue : le serveur répond de nouveau
                                    ensuite (délai dépassé ponctuel).
GET /__log renvoie le journal des requêtes depuis le dernier changement de mode.
"""
import http.client
import json
import re
import sys
import threading
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(sys.argv[1])
TARGET = urllib.parse.urlsplit(sys.argv[2])
lock = threading.Lock()
state = {"mode": "pass", "count": 0, "down": False, "log": []}

HOP = {"connection", "keep-alive", "proxy-authenticate", "proxy-authorization",
       "te", "trailers", "transfer-encoding", "upgrade", "host", "content-length"}

# Dernier segment non numérique du chemin, au singulier
KINDS = {"sites_groups": "sites_group", "sites": "site", "visits": "visit",
         "observations": "observation", "observation_details": "observation_detail"}


def kind_of(path):
    segments = [s for s in urllib.parse.urlsplit(path).path.split("/") if s]
    while segments and re.fullmatch(r"\d+", segments[-1]):
        segments.pop()
    if not segments:
        return None
    last = segments[-1]
    return KINDS.get(last, last)


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *args):
        pass

    def _log(self, line):
        print(line, flush=True)
        with lock:
            state["log"].append(line)

    def _reply(self, status, data, ctype="text/plain"):
        self.send_response(status)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _cut(self, why):
        self._log(f"COUPÉ {self.command} {self.path} ({why})")
        self.close_connection = True
        try:
            self.connection.shutdown(2)
        except OSError:
            pass

    def _forward(self, body):
        conn = http.client.HTTPConnection(TARGET.hostname, TARGET.port, timeout=120)
        headers = {k: v for k, v in self.headers.items() if k.lower() not in HOP}
        headers["Host"] = f"{TARGET.hostname}:{TARGET.port}"
        conn.request(self.command, self.path, body=body, headers=headers)
        resp = conn.getresponse()
        data = resp.read()
        conn.close()
        return resp, data

    def _handle(self):
        if self.path.startswith("/__mode/"):
            new = urllib.parse.unquote(self.path[len("/__mode/"):])
            with lock:
                state.update(mode=new, count=0, down=False, log=[])
            print(f"MODE {new}", flush=True)
            return self._reply(200, b"ok")
        if self.path == "/__log":
            with lock:
                data = json.dumps(state["log"], ensure_ascii=False).encode()
            return self._reply(200, data, "application/json")

        length = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(length) if length else None

        with lock:
            mode, down = state["mode"], state["down"]
        if mode == "down" or down:
            return self._cut("serveur arrêté")

        cut_after = False
        if mode.startswith(("cut:", "once:")):
            prefix, method, kind, n, when = mode.split(":")
            if self.command == method and kind_of(self.path) == kind:
                with lock:
                    state["count"] += 1
                    hit = state["count"] == int(n)
                    if hit and prefix == "cut":
                        state["down"] = True
                if hit and when == "before":
                    return self._cut(f"{method} {kind} n°{n}, avant le serveur")
                cut_after = hit and when == "after"

        resp, data = self._forward(body)
        if cut_after:
            self._log(f"{resp.status} {self.command} {self.path} (enregistré)")
            return self._cut("réponse perdue")
        if self.command != "GET":
            self._log(f"{resp.status} {self.command} {self.path}")
        self.send_response(resp.status, resp.reason)
        for k, v in resp.getheaders():
            if k.lower() not in HOP:
                self.send_header(k, v)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    do_GET = do_POST = do_PATCH = do_PUT = do_DELETE = do_OPTIONS = do_HEAD = _handle


ThreadingHTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
