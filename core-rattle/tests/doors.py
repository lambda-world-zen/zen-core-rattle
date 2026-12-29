"""Do the network doors carry traffic whole?   python3 doors.py <core> <work folder> <config home>
A server outside answers on one socket. Inside, twenty clients at once send 3 MB each and must get it back changed."""
import os, socket, subprocess, sys, tempfile, threading
core, work, config = map(os.path.realpath, sys.argv[1:])
base = tempfile.mkdtemp(dir=work); ws, scratch = base + '/workspace', base + '/scratch'
os.mkdir(ws); os.mkdir(scratch); path = base + '/door'
server = socket.socket(socket.AF_UNIX); server.bind(path); server.listen(64)
def answer(c):
    data = b''
    while part := c.recv(65536): data += part      # the client's end of sending must arrive
    c.sendall(bytes(255 - b for b in data)); c.close()
def serve():
    while True: threading.Thread(target=answer, args=(server.accept()[0],), daemon=True).start()
threading.Thread(target=serve, daemon=True).start()
CLIENT = r'''
import os, socket, threading
good = []
def one(n):
    sent = os.urandom(3_000_000); c = socket.create_connection(('127.0.0.1', 18080)); got = b''
    t = threading.Thread(target=lambda: (c.sendall(sent), c.shutdown(socket.SHUT_WR))); t.start()
    while part := c.recv(65536): got += part
    t.join(); good.append(got == bytes(255 - b for b in sent))
all_ = [threading.Thread(target=one, args=(n,)) for n in range(20)]
[t.start() for t in all_]; [t.join() for t in all_]
print(sum(good), 'of 20 whole')
early = socket.create_connection(('127.0.0.1', 18080)); early.close()   # hanging up must not end the core
try: socket.create_connection(('127.0.0.1', 18081), 1); print('another port answered')
except OSError: print('another port refused')
raise SystemExit(7)
'''
def run(*command):
    r = subprocess.run([core, 'run', '--read-own', '--no-network', '--door', '18080=' + path, 'claude', ws, scratch, config, '--', *command], capture_output=True, text=True, timeout=60)
    return r.returncode, (r.stdout + r.stderr).strip()
bad = 0
for name, command, want in [('traffic and exit code', ['python3', '-c', CLIENT], (7, '20 of 20 whole\nanother port refused')),
                            ('killed by a signal', ['bash', '-c', 'kill -9 $$'], (137, '')),
                            ('no such program', ['/no/such/program'], (125, 'zen-core: /no/such/program: '))]:
    got = run(*command); ok = got[0] == want[0] and (got[1] == want[1] or name.startswith('no such') and got[1].startswith(want[1]))
    print('pass' if ok else 'FAIL', name, '' if ok else got); bad |= not ok
sys.exit(bad)
