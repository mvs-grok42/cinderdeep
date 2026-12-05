#!/usr/bin/env python3
"""Generate every art and audio asset for Cinderdeep procedurally.
All output is original and dedicated to the public domain (CC0) by the author.
Run:  python3 tools/gen_assets.py   (needs Pillow, numpy, ffmpeg for .ogg music)
"""
import json, math, os, random, subprocess, wave
import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'project', 'assets')
OUTLINE = (20, 12, 24, 255)
random.seed(7)

def C(h, a=255):
    h = h.lstrip('#'); return (int(h[0:2],16), int(h[2:4],16), int(h[4:6],16), a)

def outline(im):
    a = np.array(im); h, w = a.shape[:2]; op = a[:,:,3] > 0
    out = a.copy()
    for y in range(h):
        for x in range(w):
            if op[y,x]: continue
            for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                xx,yy = x+dx,y+dy
                if 0<=xx<w and 0<=yy<h and op[yy,xx]:
                    out[y,x] = OUTLINE; break
    return Image.fromarray(out)

def canvas(w,h): 
    im = Image.new('RGBA',(w,h),(0,0,0,0)); return im, ImageDraw.Draw(im)

# ---------------- player (16x24) ----------------
CLOAK, CLOAK_L, CLOAK_D = C('3b4a6b'), C('5b77a6'), C('2a3350')
FLAME, FLAME_B, SCARF, BOOT = C('ff9a3c'), C('fff2a8'), C('b23a48'), C('2b2633')

def player(legs='stand', bob=0, arm=0):
    im, d = canvas(16,24); y = bob
    d.polygon([(4,9+y),(11,9+y),(13,19+y),(2,19+y)], fill=CLOAK)
    d.line([(4,10+y),(3,18+y)], fill=CLOAK_L)
    d.ellipse([3,1+y,12,10+y], fill=CLOAK_D)
    d.ellipse([5,3+y,10,8+y], fill=FLAME)
    d.point([(7,4+y),(8,2+y),(9,1+y)], fill=FLAME_B)
    d.point([(6,5+y),(9,5+y)], fill=C('ffffff'))
    d.rectangle([3,9+y,12,10+y], fill=SCARF); d.point([(13,10+y),(14,11+y)], fill=SCARF)
    L = {'stand': [(5,20,6,23),(9,20,10,23)], 'run0': [(3,20,4,22),(10,20,11,23)],
         'run1': [(6,20,7,23),(8,20,9,22)], 'run2': [(4,20,5,23),(10,20,11,22)],
         'run3': [(7,20,8,22),(8,20,9,23)], 'jump': [(4,19,5,21),(9,19,10,22)],
         'fall': [(4,20,5,23),(10,19,11,21)], 'wall': [(5,19,6,22),(9,20,10,23)]}[legs]
    for r in L: d.rectangle([r[0], r[1]+min(y,0), r[2], r[3]], fill=BOOT)
    if arm: d.rectangle([11,12+y,14,13+y], fill=CLOAK_L)
    return outline(im)

def roll_ball():
    im, d = canvas(16,16)
    d.ellipse([1,1,14,14], fill=CLOAK); d.arc([3,3,12,12], 30, 200, fill=CLOAK_L)
    d.ellipse([9,4,12,7], fill=FLAME); d.rectangle([2,8,6,9], fill=SCARF)
    return outline(im)

# ---------------- enemies ----------------
def shambler(f):
    im, d = canvas(18,22); b = f % 2
    body, skin, eye = C('4e5d3a'), C('7d8f58'), C('e8f06a')
    d.ellipse([3,4+b,14,17+b], fill=body)
    d.ellipse([7,1+b,15,9+b], fill=skin)
    d.point([(12,4+b),(14,4+b)], fill=eye)
    d.rectangle([1,9+b,4,15+b], fill=skin)   # long arm
    d.rectangle([12,10+b,16,12+b], fill=skin)
    d.rectangle([5,17,7,21] if b else [4,17,6,21], fill=C('3a3528'))
    d.rectangle([10,17,12,21] if b else [11,17,13,21], fill=C('3a3528'))
    return outline(im)

def shambler_wind():
    im, d = canvas(18,22)
    body, skin, eye = C('4e5d3a'), C('7d8f58'), C('ff5a3a')
    d.ellipse([3,5,14,18], fill=body); d.ellipse([5,2,13,10], fill=skin)
    d.point([(10,5),(12,5)], fill=eye)
    d.rectangle([0,0,3,8], fill=skin); d.rectangle([13,0,16,7], fill=skin)
    d.rectangle([4,18,6,21], fill=C('3a3528')); d.rectangle([11,18,13,21], fill=C('3a3528'))
    return outline(im)

def wisp(f):
    im, d = canvas(14,16)
    core, edge = C('9fe6ff'), C('3f8fd8')
    off = [0,1][f%2]
    d.polygon([(2,9),(4,2+off),(6,6),(7,0),(9,5),(11,2-off),(12,9)], fill=edge)
    d.ellipse([2,5,12,15], fill=edge); d.ellipse([4,7,10,13], fill=core)
    d.point([(5,9),(8,9)], fill=C('102040')); d.point([(5,10),(8,10)], fill=C('102040'))
    return outline(im)

def archer(f):
    im, d = canvas(16,22)
    bone, dark, bow = C('d8d2c0'), C('8a8270'), C('8a5a2b')
    d.ellipse([4,0,11,7], fill=bone); d.point([(6,3),(9,3)], fill=C('c02020'))
    d.rectangle([7,7,8,15], fill=bone)
    for yy in (9,11,13): d.line([(5,yy),(10,yy)], fill=dark)
    d.rectangle([6,15,7,21], fill=bone); d.rectangle([9,15,10,21], fill=bone)
    pull = 2 if f else 0
    d.arc([10-pull,4,16,18], 270, 90, fill=bow, width=2)
    d.line([(13-pull,5),(13-pull-pull,11),(13-pull,17)], fill=C('eeeeee'))
    d.line([(8,10),(12-pull,10)], fill=bone)
    return outline(im)

def boss(f, wind=False):
    im, d = canvas(44,48)
    armor, armor_l, core, horn = C('4a2f2a'), C('7a4a3a'), C('ffb347'), C('d9c7a0')
    b = f % 2
    d.rectangle([10,40,17,47], fill=C('2b1d1a')); d.rectangle([26,40,33,47], fill=C('2b1d1a'))
    d.ellipse([5,14+b,38,44], fill=armor)
    d.ellipse([9,17+b,34,40], fill=armor_l)
    d.ellipse([16,22+b,27,33+b], fill=core if not wind else C('fff2a8'))
    d.ellipse([18,24+b,25,31+b], fill=C('fff2a8'))
    d.ellipse([13,2+b,30,19+b], fill=armor)
    d.polygon([(13,8+b),(4,0),(11,12+b)], fill=horn); d.polygon([(30,8+b),(39,0),(32,12+b)], fill=horn)
    d.rectangle([17,9+b,26,11+b], fill=core)
    arm_y = 6 if wind else 20
    d.rectangle([0,arm_y+b,7,arm_y+16+b], fill=armor_l); d.rectangle([36,arm_y+b,43,arm_y+16+b], fill=armor_l)
    return outline(im)

# ---------------- items / fx ----------------
def icon(kind):
    im, d = canvas(16,16)
    if kind == 'sword':
        d.line([(3,12),(12,3)], fill=C('dfe6f0'), width=2); d.line([(4,13),(13,4)], fill=C('9aa6b8'))
        d.line([(2,9),(6,13)], fill=C('c8a040'), width=2); d.rectangle([1,13,3,14], fill=C('6a4020'))
    elif kind == 'spear':
        d.line([(1,14),(11,4)], fill=C('8a5a2b'), width=2); d.polygon([(10,2),(14,1),(13,5),(11,6)], fill=C('dfe6f0'))
    elif kind == 'daggers':
        d.line([(2,13),(8,7)], fill=C('dfe6f0'), width=2); d.line([(8,13),(14,7)], fill=C('dfe6f0'), width=2)
        d.rectangle([1,13,3,14], fill=C('b23a48')); d.rectangle([7,13,9,14], fill=C('b23a48'))
    elif kind == 'bow':
        d.arc([2,1,14,15], 300, 60, fill=C('8a5a2b'), width=2); d.line([(11,2),(11,14)], fill=C('eeeeee'))
        d.line([(2,8),(12,8)], fill=C('d8d2c0')); d.polygon([(1,8),(4,6),(4,10)], fill=C('dfe6f0'))
    elif kind == 'firebomb':
        d.ellipse([3,5,13,15], fill=C('3a3a48')); d.rectangle([7,2,9,5], fill=C('8a8a9a'))
        d.point([(8,1),(9,0),(10,1)], fill=C('ff9a3c')); d.point([(6,8)], fill=C('8a8aa0'))
    elif kind == 'flask':
        d.rectangle([6,1,9,4], fill=C('8a6a4a')); d.ellipse([2,4,13,15], fill=C('c0303a')); d.ellipse([4,6,8,10], fill=C('ff8080'))
    elif kind == 'ember':
        d.polygon([(8,1),(13,8),(8,15),(3,8)], fill=C('ff9a3c')); d.polygon([(8,4),(11,8),(8,12),(5,8)], fill=C('fff2a8'))
    elif kind == 'chest':
        d.rectangle([1,5,14,14], fill=C('7a4a2a')); d.rectangle([1,5,14,8], fill=C('9a6a3a')); d.rectangle([7,8,8,11], fill=C('e0c040'))
    elif kind == 'arrow':
        im, d = canvas(14,5); d.line([(0,2),(11,2)], fill=C('d8d2c0')); d.polygon([(10,0),(13,2),(10,4)], fill=C('dfe6f0')); d.point([(0,1),(0,3),(1,1),(1,3)], fill=C('b23a48'))
    elif kind == 'fireball':
        im, d = canvas(10,10); d.ellipse([0,0,9,9], fill=C('ff6a20')); d.ellipse([2,2,7,7], fill=C('fff2a8'))
    elif kind == 'heart':
        d.ellipse([1,3,8,10], fill=C('e04050')); d.ellipse([7,3,14,10], fill=C('e04050')); d.polygon([(1,8),(14,8),(8,15)], fill=C('e04050'))
    elif kind == 'pause':
        d.rectangle([4,3,6,12], fill=C('ffffff')); d.rectangle([9,3,11,12], fill=C('ffffff'))
    return outline(im)

def door():
    im, d = canvas(24,32)
    d.rectangle([0,4,23,31], fill=C('3a2a2a')); d.ellipse([0,0,23,14], fill=C('3a2a2a'))
    d.rectangle([4,8,19,31], fill=C('120a10')); d.ellipse([4,4,19,16], fill=C('120a10'))
    for i in range(6):
        d.point([(6+random.randint(0,11), 12+random.randint(0,18))], fill=C('ff9a3c'))
    return outline(im)

def altar():
    im, d = canvas(20,12)
    d.rectangle([2,4,17,11], fill=C('5a5a6a')); d.rectangle([0,2,19,4], fill=C('7a7a8a'))
    return outline(im)

# ---------------- tiles (16x16) ----------------
BIOMES = [
    dict(stone='46506a', stone_l='5f6c8c', stone_d='2c3247', bg='1e2233', bg_l='262b40', accent='6fc0a8', plat='6a5a48'),
    dict(stone='6a3e34', stone_l='8e5643', stone_d='3d2320', bg='2a1716', bg_l='361e1b', accent='ff8a3c', plat='7a5a40'),
]
def tile_set():
    T = 16; cols = 8; im = Image.new('RGBA', (T*cols, T*len(BIOMES)), (0,0,0,0)); rnd = random.Random(3)
    for r, b in enumerate(BIOMES):
        oy = r*T
        def px(x,y,c): im.putpixel((x,oy+y) if False else (x,y+oy), c)
        for kind in range(cols):
            ox = kind*T
            tile = Image.new('RGBA',(T,T),(0,0,0,0)); d = ImageDraw.Draw(tile)
            if kind in (0,1):
                d.rectangle([0,0,15,15], fill=C(b['stone']))
                for y in range(0,16,8):
                    off = 0 if (y//8)%2==0 else 8
                    d.line([(0,y),(15,y)], fill=C(b['stone_d']))
                    d.line([(off,y),(off,y+7)], fill=C(b['stone_d']))
                for _ in range(10):
                    d.point((rnd.randint(0,15), rnd.randint(0,15)), fill=C(b['stone_l'] if rnd.random()<.5 else b['stone_d']))
                if kind == 1:
                    d.rectangle([0,0,15,2], fill=C(b['stone_l'])); d.line([(0,3),(15,3)], fill=C(b['stone_d']))
                    for x in range(0,16,3): d.point((x, 0), fill=C(b['accent']))
            elif kind == 2:
                d.rectangle([0,0,15,4], fill=C(b['plat'])); d.line([(0,0),(15,0)], fill=C('c0a080'))
                d.line([(2,5),(2,10)], fill=C(b['plat'])); d.line([(13,5),(13,10)], fill=C(b['plat']))
            elif kind == 3:
                for x in range(0,16,4): d.polygon([(x,15),(x+2,6),(x+3,15)], fill=C('c8c8d0'))
                d.rectangle([0,14,15,15], fill=C(b['stone_d']))
            elif kind in (4,5):
                d.rectangle([0,0,15,15], fill=C(b['bg']))
                for y in range(0,16,8):
                    off = 4 if (y//8)%2==0 else 12
                    d.line([(0,y),(15,y)], fill=C(b['bg_l'])); d.line([(off,y),(off,y+7)], fill=C(b['bg_l']))
                if kind == 5:
                    d.rectangle([5,3,10,12], fill=C('0c0a12')); d.line([(7,3),(7,12)], fill=C(b['bg_l'])); d.line([(5,7),(10,7)], fill=C(b['bg_l']))
            elif kind == 7:   # ladder (drawn over the background wall)
                d.rectangle([0,0,15,15], fill=C(b['bg']))
                d.rectangle([2,0,3,15], fill=C(b['plat'])); d.rectangle([12,0,13,15], fill=C(b['plat']))
                for y in range(2,16,5): d.rectangle([2,y,13,y+1], fill=C('c0a080'))
            elif kind == 6:
                d.rectangle([0,0,15,15], fill=C(b['bg']))
                d.rectangle([6,6,9,12], fill=C('5a4030')); d.ellipse([5,1,10,7], fill=C(b['accent'])); d.ellipse([6,3,9,6], fill=C('fff2a8'))
            im.paste(tile, (ox, oy))
    return im

# ---------------- pack ----------------
def build_art():
    sprites = {}
    sprites['player_idle_0'] = player('stand', 0); sprites['player_idle_1'] = player('stand', 1)
    for i in range(4): sprites[f'player_run_{i}'] = player(f'run{i}', i%2)
    sprites['player_jump_0'] = player('jump'); sprites['player_fall_0'] = player('fall')
    sprites['player_wall_0'] = player('wall'); sprites['player_attack_0'] = player('stand', 0, arm=1)
    sprites['player_roll_0'] = roll_ball()
    for i in range(2): sprites[f'shambler_walk_{i}'] = shambler(i)
    sprites['shambler_wind_0'] = shambler_wind()
    for i in range(2): sprites[f'wisp_fly_{i}'] = wisp(i)
    for i in range(2): sprites[f'archer_aim_{i}'] = archer(i)
    for i in range(2): sprites[f'boss_idle_{i}'] = boss(i)
    sprites['boss_wind_0'] = boss(0, True)
    for k in ['sword','spear','daggers','bow','firebomb','flask','ember','chest','arrow','fireball','heart','pause']:
        sprites['icon_'+k] = icon(k)
    sprites['door'] = door(); sprites['altar'] = altar()
    # shelf pack into 256-wide atlas
    W = 256; x = y = shelf = 0; rects = {}
    items = sorted(sprites.items(), key=lambda kv: -kv[1].size[1])
    for name, im in items:
        w, h = im.size
        if x + w > W: x = 0; y += shelf + 1; shelf = 0
        rects[name] = [x, y, w, h]; x += w + 1; shelf = max(shelf, h)
    H = 1
    while H < y + shelf + 1: H *= 2
    atlas = Image.new('RGBA', (W, H), (0,0,0,0))
    for name, im in sprites.items(): atlas.paste(im, tuple(rects[name][:2]))
    atlas.save(os.path.join(ROOT, 'atlas.png'))
    json.dump(rects, open(os.path.join(ROOT, 'atlas.json'), 'w'), indent=0, sort_keys=True)
    tile_set().save(os.path.join(ROOT, 'tiles.png'))
    # icons (PWA / app icon)
    big = Image.new('RGBA', (512,512), C('140c16'))
    d = ImageDraw.Draw(big)
    d.ellipse([56,56,456,456], fill=C('2a1a22'))
    p = player('stand').resize((16*18, 24*18), Image.NEAREST)
    big.alpha_composite(p, (512//2 - p.size[0]//2 + 10, 40))
    big.save(os.path.join(ROOT, '..', 'icon.png'))
    for s in (144, 180, 512):
        big.resize((s,s), Image.LANCZOS).save(os.path.join(ROOT, f'icon_{s}.png'))
    print('art:', len(sprites), 'sprites, atlas', atlas.size)

# ---------------- audio ----------------
SR = 22050
def write_wav(path, sig):
    sig = np.clip(sig, -1, 1); data = (sig * 32000).astype('<i2')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data.tobytes())

def env(n, a=0.005, r=None):
    t = np.arange(n)/SR; e = np.minimum(1, t/max(a,1e-4))
    if r is None: r = n/SR
    return e * np.exp(-t/ max(r,1e-4) * 3)

def tone(freq0, freq1, dur, wave_='square', vol=0.5):
    n = int(SR*dur); f = np.linspace(freq0, freq1, n); ph = np.cumsum(f)/SR
    if wave_ == 'square': s = np.sign(np.sin(2*np.pi*ph))
    elif wave_ == 'saw': s = 2*(ph%1)-1
    elif wave_ == 'tri': s = 2*np.abs(2*(ph%1)-1)-1
    else: s = np.sin(2*np.pi*ph)
    return s*vol

rng = np.random.default_rng(11)
def noise(dur, vol=0.5, lp=0.0):
    n = int(SR*dur); s = rng.uniform(-1,1,n)
    if lp > 0:
        out = np.zeros(n); acc = 0
        for i in range(n): acc += (s[i]-acc)*lp; out[i] = acc
        s = out / max(1e-3, np.abs(out).max())
    return s*vol

def build_sfx():
    D = os.path.join(ROOT, 'sfx')
    S = {}
    s = tone(300, 700, 0.12, 'square', 0.25); S['jump'] = s*env(len(s), r=0.1)
    s = noise(0.12, 0.6, 0.25); S['swing'] = s*env(len(s), 0.01, 0.06)
    s = tone(160, 60, 0.12, 'sine', 0.8) + noise(0.12, 0.4, 0.4); S['hit'] = s*env(len(s), r=0.08)
    s = tone(400, 120, 0.25, 'saw', 0.4) + noise(0.25, 0.2, 0.3); S['hurt'] = s*env(len(s), r=0.18)
    s = np.concatenate([tone(f, f, 0.06, 'square', 0.25) for f in (660, 880, 1100, 1320)]); S['pickup'] = s*env(len(s), r=0.4)
    s = tone(1200, 1700, 0.07, 'tri', 0.4); S['ember'] = s*env(len(s), r=0.05)
    s = noise(0.25, 0.4, 0.08); S['roll'] = s*env(len(s), 0.05, 0.15)
    s = tone(220, 180, 0.15, 'tri', 0.5) + noise(0.05, 0.3, 0.5).tolist() + [0]*0 if False else tone(220,180,0.15,'tri',0.5); S['bow'] = s*env(len(s), r=0.08)
    s = noise(0.6, 0.9, 0.12) + tone(90, 30, 0.6, 'sine', 0.6); S['explode'] = s*env(len(s), r=0.35)
    s = tone(110, 55, 0.9, 'saw', 0.5) + noise(0.9, 0.2, 0.1); S['roar'] = s*env(len(s), 0.1, 0.6)
    s = tone(300, 40, 0.8, 'square', 0.35); S['death'] = s*env(len(s), r=0.6)
    s = np.concatenate([tone(f, f, 0.1, 'tri', 0.4) for f in (392, 523, 659, 784)]); S['door'] = s*env(len(s), r=0.5)
    s = tone(880, 880, 0.05, 'square', 0.2); S['select'] = s*env(len(s), r=0.04)
    s = tone(500, 900, 0.35, 'sine', 0.5); S['heal'] = s*env(len(s), 0.05, 0.3)
    s = tone(200, 90, 0.1, 'square', 0.35); S['enemy_die'] = (s + noise(0.1,0.3,0.3))*env(len(s), r=0.1)
    for k, v in S.items(): write_wav(os.path.join(D, k+'.wav'), np.asarray(v))
    print('sfx:', len(S))

NOTE = lambda m: 440 * 2 ** ((m-69)/12)
def build_music(name, root, bpm, scale, seed):
    r = random.Random(seed); beat = 60/bpm; bars = 8; step = beat/2
    n = int(SR*beat*4*bars); out = np.zeros(n)
    prog = [0, 5, 3, 4, 0, 5, 6, 4]
    def add(sig, start):
        i = int(start*SR); j = min(n, i+len(sig)); out[i:j] += sig[:j-i]
    for b in range(bars):
        deg = prog[b]; base = root + scale[deg % 7] - 12
        for k in range(8):
            t = (b*8+k)*step
            s = tone(NOTE(base), NOTE(base), step*0.9, 'tri', 0.35); add(s*env(len(s), 0.005, step*1.5), t)
            if k % 2 == 0 or r.random() < .3:
                chord = [scale[(deg+i) % 7] + 12*((deg+i)//7) for i in (0,2,4,7)]
                m = root + 12 + chord[(k + b) % 4]
                s = tone(NOTE(m), NOTE(m), step*0.7, 'square', 0.09); add(s*env(len(s), 0.005, step), t)
            if k in (0, 4):
                s = tone(120, 40, 0.15, 'sine', 0.6); add(s*env(len(s), r=0.12), t)
            if k in (2, 6):
                s = noise(0.08, 0.25, 0.5); add(s*env(len(s), r=0.05), t)
    out = out / max(1e-3, np.abs(out).max()) * 0.6
    tmp = os.path.join(ROOT, 'music', name + '.wav'); write_wav(tmp, out)
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',tmp,'-c:a','libvorbis','-q:a','3', tmp[:-4]+'.ogg'], check=True)
    os.remove(tmp)
    print('music:', name, round(n/SR,1), 's')

if __name__ == '__main__':
    os.makedirs(os.path.join(ROOT,'sfx'), exist_ok=True); os.makedirs(os.path.join(ROOT,'music'), exist_ok=True)
    build_art(); build_sfx()
    MINOR = [0,2,3,5,7,8,10]; PHRYG = [0,1,3,5,7,8,10]
    build_music('crypt', 57, 100, MINOR, 1)
    build_music('ramparts', 52, 124, PHRYG, 2)
    build_music('title', 50, 80, MINOR, 3)
