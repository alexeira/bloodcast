"""A local, loopback-only feed for the update lab. Modes: good, badsig, badhash, cut, slow."""
import http.server, os, sys, time

root = sys.argv[1]
port = int(sys.argv[2])

class Feed(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args): pass
    def do_GET(self):
        mode_file = os.path.join(root, 'mode')
        mode = open(mode_file).read().strip() if os.path.exists(mode_file) else 'good'
        with open(os.path.join(root, 'requests.log'), 'a') as log:
            log.write(mode + ' ' + self.path + '\n')
        path = self.path.split('?')[0]
        when = 'bad' if mode == 'badsig' else 'badhash' if mode == 'badhash' else ''
        if path in ('/update.json', '/update.json.sig', '/update-windows.json', '/update-windows.json.sig'):
            p = os.path.join(root, 'feed', when, path.lstrip('/'))
            if not when:
                p = os.path.join(root, 'feed', path.lstrip('/'))
        elif path in ('/Bloodcast.zip', '/Bloodcast-windows.zip'):
            name = path.lstrip('/')
            p = os.path.join(root, 'feed', name)
            if not os.path.exists(p) and name == 'Bloodcast-windows.zip':
                p = os.path.join(root, 'feed', 'Bloodcast.zip')
        else:
            self.send_error(404); return
        if not os.path.exists(p):
            self.send_error(404); return
        data = open(p, 'rb').read()
        self.send_response(200)
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        if path in ('/Bloodcast.zip', '/Bloodcast-windows.zip') and mode == 'cut':
            self.wfile.write(data[:len(data)//3]); self.wfile.flush(); return
        if path in ('/Bloodcast.zip', '/Bloodcast-windows.zip') and mode == 'slow':
            step = max(1, len(data)//40)
            for i in range(0, len(data), step):
                self.wfile.write(data[i:i+step]); self.wfile.flush(); time.sleep(0.06)
            return
        self.wfile.write(data)

http.server.ThreadingHTTPServer(('127.0.0.1', port), Feed).serve_forever()
