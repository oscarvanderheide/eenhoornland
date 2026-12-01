# Dev server for the game and the browser tests: like `python3 -m http.server 8765`, but with a bigger connection
# queue, so the browser loading many modules at once never gets a dropped connection. Usage: python3 serve.py [port]
# It stops by itself after 20 minutes without a request (IDLE=<minutes> to change, IDLE=0 never), so a server a session
# forgot does not keep running for days and eat the laptop's battery (Oscar, 2026-12-01: five were found, the oldest a week old).
import http.server, functools, os, sys, threading, time
class Server(http.server.ThreadingHTTPServer): request_queue_size = 128
class Handler(http.server.SimpleHTTPRequestHandler):
    def handle(self):
        Server.last = time.time(); super().handle()
port = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
idle = float(os.environ.get('IDLE', '20')) * 60
srv = Server(('127.0.0.1', port), functools.partial(Handler, directory=os.path.dirname(os.path.abspath(__file__))))
Server.last = time.time()
def watch():
    while time.time() - Server.last < idle: time.sleep(min(30, idle / 4))
    print(f'no request for {idle / 60:g} minutes: stopping', flush=True); srv.shutdown()
if idle > 0: threading.Thread(target=watch, daemon=True).start()
print(f'http://127.0.0.1:{port}/', flush=True); srv.serve_forever()
