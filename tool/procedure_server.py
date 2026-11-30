#!/usr/bin/env python3
"""Serves X-Plane's IFR procedures (CIFP) to Flightsim Companion on the LAN.

Run on the PC with X-Plane:

    python3 procedure_server.py "/path/to/X-Plane 12" [--port 8088]

GET /                 -> {"name", "airac", "source"}
GET /procedures/EDDF  -> {"airport", "airac", "source", "cifp": "<EDDF.dat>",
                          "fixes": {"DF967/ED": [lat, lon], ...}}

Read-only, standard library only. Like X-Plane, files in "Custom Data"
(e.g. Navigraph) take precedence over "Resources/default data".
"""
import argparse
import json
import pathlib
import re
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


def data_file(root, name):
    """(path, source) of a data file, Custom Data first."""
    for source, base in (('custom', root / 'Custom Data'),
                         ('default', root / 'Resources' / 'default data')):
        p = base / name
        if p.exists():
            return p, source
    return None, None


def airac_of(path):
    """Data cycle from the header ("... data cycle 2406, ...")."""
    with open(path, encoding='latin-1') as f:
        for _ in range(3):
            m = re.search(r'data cycle (\d{4})', f.readline())
            if m:
                return m.group(1)
    return None


def load_fixes(root):
    """(ident, region) -> [(terminal area, lat, lon)] from earth_fix.dat."""
    fixes = {}
    path, _ = data_file(root, 'earth_fix.dat')
    if path is None:
        return fixes
    with open(path, encoding='latin-1') as f:
        for line in f:
            p = line.split()
            if len(p) < 5 or p[0] == '99':
                continue
            try:
                lat, lon = float(p[0]), float(p[1])
            except ValueError:
                continue
            fixes.setdefault((p[2], p[4]), []).append((p[3], lat, lon))
    return fixes


def load_navaids(root):
    """(ident, region) -> [(type, terminal area, lat, lon)] from earth_nav."""
    navaids = {}
    path, _ = data_file(root, 'earth_nav.dat')
    if path is None:
        return navaids
    with open(path, encoding='latin-1') as f:
        for line in f:
            p = line.split()
            if len(p) < 10 or not p[0].isdigit() or p[0] == '99':
                continue
            try:
                kind, lat, lon = int(p[0]), float(p[1]), float(p[2])
            except ValueError:
                continue
            navaids.setdefault((p[7], p[9]), []).append(
                (kind, p[8], lat, lon))
    return navaids


def runway_positions(cifp):
    """RWY:RW07C,...;N50015742,E008320467,0000; -> {'RW07C': (lat, lon)}."""
    out = {}
    for line in cifp.splitlines():
        if not line.startswith('RWY:'):
            continue
        head, _, rest = line.partition(';')
        ident = head[4:].split(',')[0].strip()
        coords = rest.split(',')
        if len(coords) < 2:
            continue
        lat, lon = dms(coords[0]), dms(coords[1])
        if lat is not None and lon is not None:
            out[ident] = (lat, lon)
    return out


def dms(s):
    """N50015742 (ddmmss.ss) / E008320467 (dddmmss.ss) -> degrees."""
    m = re.fullmatch(r'([NSEW])(\d{2,3})(\d{2})(\d{4})', s.strip())
    if not m:
        return None
    h, d, mi, se = m.groups()
    v = int(d) + int(mi) / 60 + int(se) / 100 / 3600
    return -v if h in 'SW' else v


class Data:
    def __init__(self, root):
        self.root = root
        self.fixes = load_fixes(root)
        self.navaids = load_navaids(root)
        path, self.source = data_file(root, 'earth_fix.dat')
        self.airac = airac_of(path) if path else None

    def position(self, ident, region, section, airport):
        navaid_first = section in ('D', 'PN')
        fixes = self.fixes.get((ident, region), [])
        navaids = self.navaids.get((ident, region), [])
        fix = (next((f for f in fixes if f[0] == airport), None)
               or next((f for f in fixes if f[0] == 'ENRT'), None)
               or (fixes[0] if fixes else None))
        nav = next((n for n in navaids if n[0] in (2, 3, 12, 13)), None)
        best = (nav or fix) if navaid_first else (fix or nav)
        if best is None:
            return None
        lat, lon = best[-2], best[-1]
        return [round(lat, 6), round(lon, 6)]

    def procedures(self, icao):
        path, source = data_file(self.root, f'CIFP/{icao}.dat')
        if path is None:
            return None
        cifp = path.read_text(encoding='latin-1')
        fixes = {}
        for ident, pos in runway_positions(cifp).items():
            fixes[ident] = [round(pos[0], 6), round(pos[1], 6)]
        for line in cifp.splitlines():
            kind, _, rest = line.partition(':')
            if kind not in ('SID', 'STAR', 'APPCH'):
                continue
            # seq, route type, procedure, transition, fix, region,
            # section, subsection, ...
            f = rest.split(',')
            if len(f) < 8:
                continue
            ident, region = f[4].strip(), f[5].strip()
            section = f[6].strip() + f[7].strip()
            if not ident or ident.startswith('RW'):
                continue
            key = f'{ident}/{region}'
            if key in fixes:
                continue
            pos = self.position(ident, region, section, icao)
            if pos:
                fixes[key] = pos
        return {
            'airport': icao,
            'airac': self.airac,
            'source': source,
            'cifp': cifp,
            'fixes': fixes,
        }


def handler(data):
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            parts = [p for p in self.path.split('?')[0].split('/') if p]
            if not parts:
                return self.send({'name': 'flightsim-companion procedures',
                                  'airac': data.airac,
                                  'source': data.source})
            if len(parts) == 2 and parts[0] == 'procedures' and \
                    re.fullmatch(r'[A-Z0-9]{3,4}', parts[1].upper()):
                body = data.procedures(parts[1].upper())
                if body is not None:
                    return self.send(body)
            self.send({'error': 'not found'}, 404)

        def send(self, body, status=200):
            raw = json.dumps(body).encode()
            self.send_response(status)
            self.send_header('Content-Type', 'application/json')
            self.send_header('Content-Length', str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)

        def log_message(self, fmt, *args):
            pass

    return Handler


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('xplane', type=pathlib.Path, help='X-Plane 12 folder')
    ap.add_argument('--port', type=int, default=8088)
    ap.add_argument('--bind', default='0.0.0.0')
    args = ap.parse_args()
    if not (args.xplane / 'Resources').is_dir():
        sys.exit(f'Not an X-Plane folder: {args.xplane}')
    data = Data(args.xplane)
    print(f'{len(data.fixes)} fixes, {len(data.navaids)} navaids, '
          f'AIRAC {data.airac} ({data.source}); port {args.port}',
          flush=True)
    ThreadingHTTPServer((args.bind, args.port), handler(data)).serve_forever()


if __name__ == '__main__':
    main()
