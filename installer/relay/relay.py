#!/usr/bin/env python3
"""B-1B Crew relay: a small blind UDP forwarder for crews whose networks cannot reach each other directly.

It never sees keys or cockpit data: everything it forwards is already encrypted by the players' PCs.
Python 3.8+, no packages. Run it on a machine with a public IPv4 address and one open UDP port:

    RELAY_PASS='choose-a-long-password' python3 relay.py --port 4000

Then in B-1B Crew (host only) > Advanced: relay address "your.server:4000" and the same password.
"""
import argparse, hashlib, hmac, os, socket, struct, time

HEAD = 33            # type(1) room(16) token(8) from(4) to(4)
NOBODY = 0xFFFFFFFF  # "just keep me registered"

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--port', type=int, default=4000)
    ap.add_argument('--bind', default='0.0.0.0')
    ap.add_argument('--rooms', type=int, default=200, help='crews at the same time')
    ap.add_argument('--rate', type=int, default=400000, help='bytes per second for each crew')
    a = ap.parse_args()
    word = os.environ.get('RELAY_PASS', '')
    if len(word) < 12:
        raise SystemExit('Set RELAY_PASS to a password of at least 12 characters, or strangers could use your relay.')
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 1 << 20)
    s.bind((a.bind, a.port))
    s.settimeout(5)
    if hasattr(socket, 'SIO_UDP_CONNRESET'):
        s.ioctl(socket.SIO_UDP_CONNRESET, False)
    rooms, clean = {}, time.monotonic()
    print('relay ready on UDP port', a.port, flush=True)
    while True:
        try:
            d, addr = s.recvfrom(2048)
        except socket.timeout:
            d = None
        except ConnectionResetError:
            continue
        now = time.monotonic()
        if now - clean > 5:      # forget silent players and empty crews
            clean = now
            for k in list(rooms):
                m = rooms[k]['who']
                for i in [i for i, q in m.items() if now - q[1] > 60]:
                    del m[i]
                if not m:
                    del rooms[k]
        if not d or len(d) < HEAD or d[0] != 0xB5:
            continue
        room, token = d[1:17], d[17:25]
        if not hmac.compare_digest(token, hmac.new(word.encode(), room, hashlib.sha256).digest()[:8]):
            continue
        r = rooms.get(room)
        if r is None:
            if len(rooms) >= a.rooms:
                continue
            r = rooms[room] = {'who': {}, 'left': a.rate, 't': now}
        src, dst = struct.unpack('<II', d[25:33])
        if src not in r['who'] and len(r['who']) >= 8:
            continue
        r['who'][src] = (addr, now)
        if dst == NOBODY:        # reply is never larger than the question: useless for amplification attacks
            if len(d) == HEAD:
                s.sendto(d, addr)
            continue
        r['left'] = min(a.rate, r['left'] + (now - r['t']) * a.rate)
        r['t'] = now
        to = r['who'].get(dst)
        if to and dst != src and r['left'] >= len(d):
            r['left'] -= len(d)
            try:
                s.sendto(d, to[0])
            except OSError:
                pass

if __name__ == '__main__':
    main()
