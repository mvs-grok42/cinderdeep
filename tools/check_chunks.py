#!/usr/bin/env python3
"""Rough reachability check for levels/chunks.txt: from each possible entrance (left door / top hole),
can a player with ~3.5-tile jump + double jump reach each possible exit (right door / bottom hole)?"""
import sys, collections
path = sys.argv[1] if len(sys.argv) > 1 else '/workspace/roguelite/project/levels/chunks.txt'
chunks = {}; cur = None
for line in open(path):
    line = line.rstrip('\n')
    if line.startswith(';'): continue
    if line.startswith('@chunk'):
        parts = line.split(); cur = parts[1]; chunks[cur] = {'rows': [], 'meta': dict(p.split('=') for p in parts[2:])}
    elif cur and line: chunks[cur]['rows'].append(line)

def grid(c, L, R, U, D):
    rows = c['rows']; w = max(len(r) for r in rows); h = 18
    g = [[(rows[y][x] if x < len(rows[y]) else '.') for x in range(w)] for y in range(h)]
    for x in range(w): g[0][x] = g[16][x] = g[17][x] = '#'
    for y in range(h): g[y][0] = g[y][w-1] = '#'
    m = w // 2
    for y in range(12, 16):
        if L: g[y][0] = '.'; g[y][1] = '.' if g[y][1] == '#' else g[y][1]
        if R: g[y][w-1] = '.'; g[y][w-2] = '.' if g[y][w-2] == '#' else g[y][w-2]
    for x in range(m-2, m+2):
        if U: g[0][x] = '.'
        if D: g[16][x] = g[17][x] = '.'
    return g, w, h

def solid(g, x, y, w, h):
    return x < 0 or x >= w or y < 0 or (y < h and g[y][x] == '#')

def reach(g, w, h, start):
    JUMP = 7  # single + double jump in tiles (generous)
    seen = set(); q = collections.deque([(start[0], start[1], 0)])
    while q:
        x, y, j = q.popleft()
        if (x, y, j) in seen: continue
        seen.add((x, y, j))
        if y >= h: continue
        below_solid = y + 1 >= h or g[y+1][x] in '#=' if y + 1 < h else False
        if y + 1 < h and g[y+1][x] in '#=': j = JUMP
        nxt = []
        if j > 0 and not solid(g, x, y-1, w, h): nxt.append((x, y-1, j-1))
        for dx in (-1, 1):
            if not solid(g, x+dx, y, w, h): nxt.append((x+dx, y, j if j < JUMP else j))
        if y + 1 < h and g[y+1][x] not in '#=' : nxt.append((x, y+1, 0 if j < JUMP else 0))
        if y + 1 < h and g[y+1][x] == '=': nxt.append((x, y+1, 0))  # drop through
        for n in nxt:
            if 0 <= n[0] < w and n[1] <= h: q.append(n)
    return {(x, y) for x, y, _ in seen}

bad = 0
for name, c in chunks.items():
    kind = c['meta'].get('kind')
    entries = ['start'] if kind == 'start' else ['L', 'U']
    exits = ['R'] if kind == 'start' else (['none'] if kind in ('exit', 'boss') else ['R', 'D'])
    if kind == 'boss': entries = ['L']
    for en in entries:
        for ex in exits:
            g, w, h = grid(c, en == 'L', ex == 'R', en == 'U', ex == 'D')
            if en == 'start':
                st = next((x, y) for y in range(h) for x in range(w) if g[y][x] == 'P')
            elif en == 'L': st = (0, 15)
            else: st = (w // 2, 0)
            r = reach(g, w, h, st)
            if ex == 'R': ok = (w-1, 15) in r or (w-1, 14) in r or (w-1, 13) in r or (w-1, 12) in r
            elif ex == 'D': ok = any((x, 17) in r for x in range(w//2-2, w//2+2))
            else:
                tx = [(x, y) for y in range(h) for x in range(w) if g[y][x] in 'XB']
                ok = all(t in r for t in tx)
            # items reachable?
            items = [(x, y) for y in range(h) for x in range(w) if g[y][x] in 'ck$+']
            unreach = [t for t in items if t not in r]
            flag = 'OK ' if ok else 'BAD'
            if not ok: bad += 1
            print(f"{flag} {name:22s} {en}->{ex}" + (f"  unreachable items {unreach}" if unreach else ''))
print('chunks:', len(chunks), 'problems:', bad)
