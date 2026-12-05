#!/usr/bin/env python3
"""Validate project/levels/cinderdeep.ldtk the way the game will use it. Run after every LDtk edit.

Checks
  1. structure: GridVania layout, required layers/entities, levels snapped to the 512x288 grid
  2. variant rules: every level of a slot has the same size, position, border/exit cells and door_ids
  3. links: every Door.target resolves; BiomeExit/Arrival/Victory doors exist
  4. reachability (tile-level, ability-aware, worst case over variants):
       Crypt: from PlayerStart with no abilities -> WallJump pickup -> BiomeExit door
       Ramparts: from the Arrival door with WallJump -> Dash pickup -> boss + Victory door
Exit code 1 on any error.   python3 tools/check_ldtk.py [path.ldtk] [-v]
"""
import collections, itertools, json, os, sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
args = [a for a in sys.argv[1:] if not a.startswith('-')]
PATH = args[0] if args else os.path.join(ROOT, 'project', 'levels', 'cinderdeep.ldtk')
VERBOSE = '-v' in sys.argv
T = 16
errors, warns = [], []
def err(m): errors.append(m)
def warn(m): warns.append(m)

P = json.load(open(PATH))
if P.get('worldLayout') != 'GridVania': err('worldLayout must be GridVania')
GW, GH = P['worldGridWidth'], P['worldGridHeight']
levels = P['levels'] if P['levels'] else [l for w in P['worlds'] for l in w['levels']]

def fields(obj):
    return {f['__identifier']: f['__value'] for f in obj['fieldInstances']}

class Room:
    def __init__(self, lv):
        self.lv = lv; self.id = lv['identifier']; self.f = fields(lv)
        self.slot = self.f.get('slot') or ('%d_%d' % (lv['worldX'] // GW, lv['worldY'] // GH))
        self.biome = self.f.get('biome') or 'Crypt'
        L = {li['__identifier']: li for li in lv['layerInstances']}
        ig = L.get('Collision'); self.w = ig['__cWid']; self.h = ig['__cHei']
        self.g = [ig['intGridCsv'][y * self.w:(y + 1) * self.w] for y in range(self.h)]
        self.ents = []
        for e in L['Entities']['entityInstances']:
            self.ents.append(dict(id=e['__identifier'], iid=e['iid'], px=e['px'], w=e['width'], h=e['height'],
                                  pv=e['__pivot'], f=fields(e)))
    def cell(self, e):
        x0 = e['px'][0] - e['pv'][0] * e['w']; y0 = e['px'][1] - e['pv'][1] * e['h']
        return int((x0 + e['w'] / 2) // T), int((y0 + e['h'] - 1) // T)
    def border(self):
        g = self.g
        return (tuple(g[0]), tuple(g[-2]), tuple(g[-1]), tuple(r[0] for r in g), tuple(r[-1] for r in g))
    def exits(self):
        g, w, h = self.g, self.w, self.h; ex = set()
        if all(g[y][0] != 1 for y in range(12, 16)): ex.add('L')
        if all(g[y][w - 1] != 1 for y in range(12, 16)): ex.add('R')
        if any(g[0][x] != 1 for x in range(w)): ex.add('U')
        if any(g[h - 1][x] != 1 for x in range(w)): ex.add('D')
        return ex

rooms = [Room(l) for l in levels]
by_slot = collections.defaultdict(list)
for r in rooms: by_slot[r.slot].append(r)
by_iid = {}
for r in rooms:
    for e in r.ents: by_iid[e['iid']] = (r, e)

# ---------------------------------------------------------------- 1+2 structure & variant rules
need_layers = {'Entities', 'Collision', 'Tiles'}
have_layers = {l['identifier'] for l in P['defs']['layers']}
if need_layers - have_layers: err('missing layers %s' % (need_layers - have_layers))
for r in rooms:
    lv = r.lv
    if lv['worldX'] % GW or lv['worldY'] % GH: err('%s not snapped to the GridVania grid' % r.id)
    if lv['pxWid'] % GW or lv['pxHei'] % GH: err('%s size is not a multiple of the grid cell' % r.id)
for slot, vs in sorted(by_slot.items()):
    a = vs[0]
    if len(vs) < 2: warn('slot %s has only %d variant' % (slot, len(vs)))
    for b in vs[1:]:
        if (b.lv['worldX'], b.lv['worldY'], b.w, b.h) != (a.lv['worldX'], a.lv['worldY'], a.w, a.h):
            err('%s: position/size differs from %s' % (b.id, a.id))
        elif b.border() != a.border():
            err('%s: border/exit cells differ from %s (variants must share exits)' % (b.id, a.id))
        da = sorted(e['f'].get('door_id') for e in a.ents if e['id'] == 'Door')
        db = sorted(e['f'].get('door_id') for e in b.ents if e['id'] == 'Door')
        if da != db: err('%s: door_ids %s differ from %s %s' % (b.id, db, a.id, da))
        pa = sorted(e['f'].get('ability') for e in a.ents if e['id'] == 'AbilityPickup')
        pb = sorted(e['f'].get('ability') for e in b.ents if e['id'] == 'AbilityPickup')
        if pa != pb: err('%s: ability pickups %s differ from %s %s' % (b.id, pb, a.id, pa))
        if a.biome != b.biome: err('%s: biome differs from %s' % (b.id, a.id))

# neighbouring slots must have matching openings
cells = {}
for slot, vs in by_slot.items():
    r = vs[0]; gx, gy = r.lv['worldX'] // GW, r.lv['worldY'] // GH
    for i in range(r.w // 32):
        cells[(gx + i, gy)] = r
for slot, vs in by_slot.items():
    r = vs[0]; gx, gy = r.lv['worldX'] // GW, r.lv['worldY'] // GH; ex = r.exits(); ncell = r.w // 32
    for d, (dx, dy) in {'L': (-1, 0), 'R': (ncell, 0), 'U': (0, -1), 'D': (0, 1)}.items():
        if d not in ex: continue
        o = cells.get((gx + dx, gy + dy))
        opp = {'L': 'R', 'R': 'L', 'U': 'D', 'D': 'U'}[d]
        if not o: err('%s exit %s leads nowhere' % (slot, d))
        elif opp not in o.exits(): err('%s exit %s does not meet an opening in %s' % (slot, d, o.slot))

# ---------------------------------------------------------------- 3 links
kinds = collections.Counter()
for r in rooms:
    for e in r.ents:
        if e['id'] != 'Door': continue
        kinds[e['f'].get('kind')] += 1
        t = e['f'].get('target')
        if t is None:
            if e['f'].get('kind') in ('Passage', 'BiomeExit'): err('%s: %s door "%s" has no target' % (r.id, e['f'].get('kind'), e['f'].get('door_id')))
        elif t['entityIid'] not in by_iid: err('%s: door target %s not found' % (r.id, t['entityIid']))
for k in ('BiomeExit', 'Arrival', 'Victory'):
    if not kinds[k]: err('no %s door anywhere' % k)
if not any(e['id'] == 'PlayerStart' for r in rooms for e in r.ents): err('no PlayerStart')

# ---------------------------------------------------------------- 4 reachability
JUMP = 5          # tiles: single (~3.5) + double (~2.5) jump, a little conservative
WALLJUMP = 3

def reach(r, starts, ab):
    w, h, g = r.w, r.h, r.g
    gates = set()
    for e in r.ents:
        if e['id'] == 'AbilityGate':
            need = e['f'].get('ability')
            if need not in ab:
                x0, y0 = e['px'][0] // T, e['px'][1] // T
                for yy in range(y0, y0 + e['h'] // T):
                    for xx in range(x0, x0 + e['w'] // T): gates.add((xx, yy))
    def blocked(x, y):
        if x < 0 or x >= w: return y < 12 or y > 15     # side openings
        if y < 0: return False
        if y >= h: return False
        return g[y][x] in (1, 3) or (x, y) in gates
    def standable(x, y):
        if y + 1 >= h: return False
        if x < 0 or x >= w: return False
        return g[y + 1][x] in (1, 2) or (x, y + 1) in gates or g[y][x] == 4 or g[y + 1][x] == 4
    seen = set(); q = collections.deque((sx, sy, JUMP) for sx, sy in starts)
    while q:
        x, y, j = q.popleft()
        if (x, y, j) in seen: continue
        seen.add((x, y, j))
        if x < 0 or x >= w or y < 0 or y >= h: continue   # left the room
        sup = standable(x, y)
        if sup: j = JUMP
        elif 'WallJump' in ab and (blocked(x - 1, y) or blocked(x + 1, y)) and not (x - 1 < 0 or x + 1 >= w):
            j = max(j, WALLJUMP)
        elif 'WallJump' in ab and (blocked(x - 1, y) or blocked(x + 1, y)):
            j = max(j, WALLJUMP)
        nxt = []
        if j > 0 and not blocked(x, y - 1): nxt.append((x, y - 1, j - 1 if g[y][x] != 4 else JUMP))
        for dx in (-1, 1):
            if not blocked(x + dx, y): nxt.append((x + dx, y, j))
        if y + 1 <= h and not blocked(x, y + 1): nxt.append((x, y + 1, 0 if not (y + 1 < h and g[y + 1][x] == 4) else JUMP))
        for n in nxt:
            if (n[0], n[1], n[2]) not in seen: q.append(n)
    return {(x, y) for x, y, _ in seen}

def exit_cells(r, d):
    w, h = r.w, r.h
    return {'L': [(-1, y) for y in range(12, 16)], 'R': [(w, y) for y in range(12, 16)],
            'U': [(x, -1) for x in range(w)], 'D': [(x, h) for x in range(w)]}[d]
def entry_cells(r, d):
    w, h = r.w, r.h
    if d == 'L': return [(0, 15)]
    if d == 'R': return [(w - 1, 15)]
    if d == 'U': return [(x, 0) for x in range(w) if r.g[0][x] != 1]
    return [(x, h - 1) for x in range(w) if r.g[h - 1][x] == 4] or [(x, h - 1) for x in range(w) if r.g[h - 1][x] != 1]

ABSETS = [frozenset(), frozenset({'WallJump'}), frozenset({'Dash'}), frozenset({'WallJump', 'Dash'})]
def room_graph(r, ab):
    """node -> set(nodes) inside one room. Nodes: 'L','R','U','D','start', ('ent', idx)."""
    ex = r.exits(); res = {}
    srcs = {d: entry_cells(r, d) for d in ex}
    for i, e in enumerate(r.ents):
        if e['id'] in ('PlayerStart',) or (e['id'] == 'Door' and e['f'].get('kind') in ('Arrival', 'Passage')):
            srcs[('ent', i)] = [r.cell(e)]
    for s, cs in srcs.items():
        R_ = reach(r, cs, ab)
        out = set(d for d in ex if any(c in R_ for c in exit_cells(r, d)))
        for i, e in enumerate(r.ents):
            if r.cell(e) in R_ or any((r.cell(e)[0] + dx, r.cell(e)[1]) in R_ for dx in (-1, 1)):
                out.add(('ent', i))
        res[s] = out
    return res

def key_of(r, n):
    if isinstance(n, tuple):
        e = r.ents[n[1]]
        return (e['id'], e['f'].get('door_id') or e['f'].get('ability') or e['f'].get('kind') or '')
    return n

# worst case over variants: an edge exists only if it exists in every variant
graph = {}
for slot, vs in by_slot.items():
    for ab in ABSETS:
        per = []
        for r in vs:
            gph = room_graph(r, ab)
            per.append({key_of(r, s): {key_of(r, t) for t in ts} for s, ts in gph.items()})
        common = {}
        for s in set.intersection(*[set(p) for p in per]):
            common[s] = set.intersection(*[p[s] for p in per])
        graph[(slot, ab)] = common
        if VERBOSE:
            for r, p in zip(vs, per):
                print(r.id, sorted(ab), {str(k): sorted(map(str, v)) for k, v in p.items()})

def slot_at(gx, gy): return cells.get((gx, gy))
def neighbour(slot, d):
    r = by_slot[slot][0]; gx, gy = r.lv['worldX'] // GW, r.lv['worldY'] // GH; n = r.w // 32
    o = slot_at(*{'L': (gx - 1, gy), 'R': (gx + n, gy), 'U': (gx, gy - 1), 'D': (gx, gy + 1)}[d])
    return o.slot if o else None

def explore(start_slot, start_node, ab, biome, pickup=True):
    """BFS over (slot, node). Picks up abilities as it reaches them (they persist)."""
    ab = set(ab); found = set()
    while True:
        seen = set(); q = collections.deque([(start_slot, start_node)])
        while q:
            s, n = q.popleft()
            if (s, n) in seen: continue
            seen.add((s, n))
            for t in graph[(s, frozenset(ab))].get(n, ()):
                found.add((s, t))
                if t in ('L', 'R', 'U', 'D'):
                    o = neighbour(s, t)
                    if o: q.append((o, {'L': 'R', 'R': 'L', 'U': 'D', 'D': 'U'}[t]))
                elif t[0] == 'Door' and by_slot[s][0].biome == biome:
                    # passage doors: follow target slot (same door_id)
                    for e in by_slot[s][0].ents:
                        if e['id'] == 'Door' and e['f'].get('door_id') == t[1] and e['f'].get('kind') == 'Passage' and e['f'].get('target'):
                            tr, te = by_iid[e['f']['target']['entityIid']]
                            q.append((tr.slot, ('Door', te['f'].get('door_id'))))
        new = {t[1] for (s, t) in found if isinstance(t, tuple) and t[0] == 'AbilityPickup'} - ab
        if not new or not pickup: return ab, found, seen
        ab |= new

start_slot = [r.slot for r in rooms if any(e['id'] == 'PlayerStart' for e in r.ents)][0]
ab1, found1, seen1 = explore(start_slot, ('PlayerStart', ''), set(), 'Crypt')
ok_exit = any(t == ('Door', 'exit') for _, t in found1)
print('Crypt   : abilities picked up %s; BiomeExit door reachable: %s; slots visited %d' % (sorted(ab1), ok_exit, len({s for s, _ in seen1})))
if not ok_exit: err('Crypt: BiomeExit door not reachable from PlayerStart (worst-case variants)')
if 'WallJump' not in ab1: err('Crypt: WallJump pickup not reachable')
arr = [(r.slot, e) for r in rooms for e in r.ents if e['id'] == 'Door' and e['f'].get('kind') == 'Arrival']
if arr:
    s0, e0 = arr[0]
    ab2, found2, seen2 = explore(s0, ('Door', e0['f'].get('door_id')), ab1, 'Ramparts')
    boss = any(t[0] == 'Enemy' and t[1] == 'CinderWarden' for _, t in found2 if isinstance(t, tuple))
    vic = any(t == ('Door', 'victory') for _, t in found2)
    print('Ramparts: abilities %s; boss reachable: %s; Victory door reachable: %s; slots visited %d' % (sorted(ab2), boss, vic, len({s for s, _ in seen2})))
    if not (boss and vic): err('Ramparts: boss/victory not reachable')
    # the dash gate must actually gate something: without Dash the boss must be unreachable
    _, f3, _ = explore(s0, ('Door', e0['f'].get('door_id')), {'WallJump'}, 'Ramparts', pickup=False)
    gated = not any(t == ('Door', 'victory') for _, t in f3)
    print('Ramparts: Victory door blocked without Dash: %s' % gated)
    if not gated: err('Ramparts: the boss can be reached without Dash (dash gates leak)')
_, f4, _ = explore(start_slot, ('PlayerStart', ''), set(), 'Crypt', pickup=False)
gated = not any(t == ('Door', 'exit') for _, t in f4)
print('Crypt   : BiomeExit blocked without WallJump: %s' % gated)
if not gated: err('Crypt: the exit can be reached without WallJump')

# gate effectiveness per room
for slot, vs in sorted(by_slot.items()):
    for r in vs:
        gts = [e for e in r.ents if e['id'] == 'AbilityGate']
        for gt in gts:
            need = gt['f'].get('ability')
            without = room_graph(r, frozenset({'WallJump'} if need == 'Dash' else set()))
            withab = room_graph(r, frozenset({'WallJump', 'Dash'}))
            if without == withab: warn('%s: gate (%s) does not change reachability' % (r.id, need))

nvar = sum(len(v) for v in by_slot.values())
print('slots %d, variants %d (%s)' % (len(by_slot), nvar, ', '.join('%s:%d' % (s, len(v)) for s, v in sorted(by_slot.items()))))
for w_ in warns: print('WARN ', w_)
for e_ in errors: print('ERROR', e_)
print('OK' if not errors else 'FAILED (%d errors)' % len(errors))
sys.exit(1 if errors else 0)
