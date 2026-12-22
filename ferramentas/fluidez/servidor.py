"""O servidor do medidor de fluidez: guia (xmltv) e vídeo em ciclo, só com dados inventados.

python ferramentas/fluidez/servidor.py CAMINHO_DO_FFMPEG [porta]
"""
import http.server, os, socket, subprocess, sys, tempfile, time

FF = sys.argv[1]
PORTA = int(sys.argv[2]) if len(sys.argv) > 2 else 8123
VIDEO = os.path.join(tempfile.gettempdir(), 'fluidez.ts')
if not os.path.exists(VIDEO):
    subprocess.run([FF, '-y', '-loglevel', 'error', '-f', 'lavfi', '-i', 'testsrc2=size=1280x720:rate=25', '-f', 'lavfi',
                    '-i', 'anullsrc=r=48000:cl=stereo', '-c:v', 'libx264', '-preset', 'veryfast', '-pix_fmt', 'yuv420p',
                    '-b:v', '3M', '-g', '25', '-c:a', 'aac', '-t', '60', '-f', 'mpegts', VIDEO], check=True)
DADOS = open(VIDEO, 'rb').read()


def guia():
    t0 = int(time.time()) // 1800 * 1800 - 1800
    h = lambda s: time.strftime('%Y%m%d%H%M%S +0000', time.gmtime(s))
    o = ['<?xml version="1.0" encoding="UTF-8"?><tv>']
    for i in range(5000):
        o.append(f'<channel id="c{i}"><display-name>Canal {i}</display-name></channel>')
        for k in range(4):
            o.append(f'<programme start="{h(t0 + k * 3600)}" stop="{h(t0 + k * 3600 + 3600)}" channel="c{i}">'
                     f'<title>Programa {k} do canal {i}</title><desc>Uma descrição inventada, com uma linha de texto.</desc></programme>')
    return ''.join(o + ['</tv>']).encode()


class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass

    def _dar(self, b, tipo, c=200):
        self.send_response(c); self.send_header('Content-Type', tipo); self.send_header('Content-Length', str(len(b)))
        self.end_headers(); self.wfile.write(b)

    def do_GET(self):
        p = self.path.split('?')[0]
        try:
            if p == '/xmltv.php': return self._dar(guia(), 'application/xml')
            if p.endswith('.ts'):
                self.send_response(200); self.send_header('Content-Type', 'video/mp2t'); self.end_headers()
                t, i, passo = time.time(), 0, len(DADOS) // 600  # 60 s de vídeo em 600 partes
                while True:
                    self.wfile.write(DADOS[(i % 600) * passo:(i % 600 + 1) * passo]); i += 1
                    time.sleep(max(0, t + (i - 20) * .1 - time.time()))
            self._dar(b'{}', 'application/json')
        except OSError:
            pass


socket.getfqdn = lambda *a: 'x'
http.server.ThreadingHTTPServer(('127.0.0.1', PORTA), H).serve_forever()
