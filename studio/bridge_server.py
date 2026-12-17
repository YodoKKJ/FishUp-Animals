"""Local bridge between Claude and Roblox Studio (FishBridge plugin).

Jobs: Lua files dropped into ./queue/  -> served to the plugin via GET /next
Results: plugin POSTs to /result?id=<job>  -> written to ./results/<job>.txt
Only listens on 127.0.0.1.
"""
import os, sys, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse, parse_qs

ROOT = os.path.dirname(os.path.abspath(__file__))
QUEUE = os.path.join(ROOT, 'queue')
RESULTS = os.path.join(ROOT, 'results')
os.makedirs(QUEUE, exist_ok=True)
os.makedirs(RESULTS, exist_ok=True)
sent = set()
last_poll = [0.0]


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _send(self, code, body=b''):
        self.send_response(code)
        self.send_header('Content-Type', 'text/plain; charset=utf-8')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        u = urlparse(self.path)
        if u.path == '/next':
            last_poll[0] = time.time()
            with open(os.path.join(ROOT, 'last_poll.txt'), 'w') as f:
                f.write(str(last_poll[0]))
            jobs = sorted(f for f in os.listdir(QUEUE) if f.endswith('.lua') and f not in sent)
            if not jobs:
                return self._send(200, b'')
            j = jobs[0]
            sent.add(j)
            code = open(os.path.join(QUEUE, j), 'rb').read()
            print('-> sent', j, flush=True)
            return self._send(200, j[:-4].encode() + b'\n' + code)
        if u.path == '/ping':
            return self._send(200, b'pong')
        self._send(404)

    def do_POST(self):
        u = urlparse(self.path)
        n = int(self.headers.get('Content-Length') or 0)
        body = self.rfile.read(n)
        if u.path == '/result':
            jid = parse_qs(u.query).get('id', ['unknown'])[0]
            jid = ''.join(c for c in jid if c.isalnum() or c in '-_')
            with open(os.path.join(RESULTS, jid + '.txt'), 'wb') as f:
                f.write(body)
            try:
                os.remove(os.path.join(QUEUE, jid + '.lua'))
            except OSError:
                pass
            print('<- result', jid, flush=True)
            return self._send(200, b'ok')
        if u.path == '/log':
            with open(os.path.join(ROOT, 'studio_log.txt'), 'ab') as f:
                f.write(body + b'\n')
            return self._send(200, b'ok')
        self._send(404)


if __name__ == '__main__':
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
    import socket, threading
    class S6(ThreadingHTTPServer):
        address_family = socket.AF_INET6
    try:
        s6 = S6(('::1', port), H)
        threading.Thread(target=s6.serve_forever, daemon=True).start()
    except OSError as e:
        print('no ipv6:', e, flush=True)
    print('FishBridge server on localhost:%d' % port, flush=True)
    ThreadingHTTPServer(('127.0.0.1', port), H).serve_forever()
