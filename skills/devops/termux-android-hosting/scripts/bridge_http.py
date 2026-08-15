import http.server, socketserver
import subprocess, json, sys

class H(http.server.BaseHTTPRequestHandler):
  def do_POST(self):
    try:
      n=int(self.headers.get('Content-Length',0))
      c=self.rfile.read(n).decode()
      print('[Bridge] '+c,flush=True)
      try:
        r=subprocess.run(c,shell=True,capture_output=True,text=True,timeout=10)
        d=json.dumps({'out':r.stdout,'err':r.stderr,'rc':r.returncode})
        print('[Done] rc='+str(r.returncode),flush=True)
      except Exception as e:
        d=json.dumps({'out':'','err':str(e),'rc':-1})
        print('[Err] '+str(e),flush=True)
      self.send_response(200)
      self.send_header('Content-Type','application/json')
      self.end_headers()
      self.wfile.write(d.encode())
    except Exception as e:
      print('[SocketErr] '+str(e),flush=True)
  def do_GET(self):
    try:
      self.send_response(200)
      self.end_headers()
      self.wfile.write(b'alive')
    except: pass
  def log_message(self,*a):pass

class S(socketserver.ThreadingMixIn, http.server.HTTPServer):
  daemon_threads = True
  allow_reuse_address = True

print('=== Bridge v3 :8765 ===',flush=True)
S(('0.0.0.0',8765),H).serve_forever()
