#!/usr/bin/env python3
"""Load the web export in headless Chrome with an iPhone/iPad landscape viewport and touch
emulation, tap through the menus, drive the player with multitouch, and capture screenshots.
Needs the "Web (test)" export (custom feature "testhooks"); the release build exposes no hooks.
Usage: python3 tools/web_test.py [base_url] [outdir]
"""
import json, sys, time
from playwright.sync_api import sync_playwright

BASE = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8765/index.html"
OUT = sys.argv[2] if len(sys.argv) > 2 else "/workspace/roguelite/test-shots"
UA = ("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 "
      "(KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1")
DEVICES = {
    "iphone": dict(viewport={"width": 844, "height": 390}, device_scale_factor=2, user_agent=UA),
    "ipad10": dict(viewport={"width": 1180, "height": 820}, device_scale_factor=1,
                   user_agent=UA.replace("iPhone; CPU iPhone OS", "iPad; CPU OS")),
}
results = []

def log(*a):
    print(*a, flush=True)

def state(page):
    return page.evaluate("window.__cinder || null")

def wait_scene(page, scene, timeout=120):
    t0 = time.time()
    while time.time() - t0 < timeout:
        s = state(page)
        if s and s.get("scene") == scene:
            return s
        time.sleep(0.25)
    raise RuntimeError(f"timeout waiting for scene {scene}; last={state(page)}")

def tap_btn(page, s):
    bx, by, bw, bh = s["btn"]; vw, vh = s["vs"]
    iw = page.evaluate("innerWidth"); ih = page.evaluate("innerHeight")
    k = ih / vh
    x, y = (bx + bw / 2) * k, (by + bh / 2) * k
    page.touchscreen.tap(x, y)
    return x, y

def vis(iw, ih):
    """Godot viewport size for a 480x270 base with stretch aspect 'expand'."""
    if iw / ih >= 480 / 270:
        return 270 * iw / ih, 270.0
    return 480.0, 480 * ih / iw

def touch(cdp, kind, points):
    cdp.send("Input.dispatchTouchEvent", {"type": kind, "touchPoints": points})

def run(device, query, tag, shots):
    with sync_playwright() as p:
        b = p.chromium.launch(executable_path="/usr/bin/google-chrome", headless=True,
            args=["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist",
                  "--autoplay-policy=user-gesture-required"])
        ctx = b.new_context(is_mobile=True, has_touch=True, **DEVICES[device])
        page = ctx.new_page()
        errors = []
        page.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)
        page.on("pageerror", lambda e: errors.append(str(e)))
        t0 = time.time()
        page.goto(BASE + query)
        s = wait_scene(page, "tap", 180)
        boot = time.time() - t0
        log(f"[{tag}] booted to tap screen in {boot:.1f}s")
        page.screenshot(path=f"{OUT}/{tag}_0_tap.png")
        tap_btn(page, s)
        s = wait_scene(page, "title", 30)
        log(f"[{tag}] title screen shown (tapped 'Tap to begin')")
        page.screenshot(path=f"{OUT}/{tag}_1_title.png")
        tap_btn(page, s)
        s = wait_scene(page, "world", 60)
        time.sleep(2.0)
        s0 = state(page)
        log(f"[{tag}] in run: {s0}")
        iw = page.evaluate("innerWidth"); ih = page.evaluate("innerHeight")
        cdp = ctx.new_cdp_session(page)
        # finger 0 on the left half = floating stick; drag right and hold
        sx, sy = iw * 0.12, ih * 0.75
        touch(cdp, "touchStart", [{"x": sx, "y": sy, "id": 0}])
        for i in range(1, 9):
            touch(cdp, "touchMove", [{"x": sx + i * 6, "y": sy, "id": 0}])
            time.sleep(0.03)
        time.sleep(1.2)
        s1 = state(page)
        # second finger: tap the JUMP button while still holding the stick (multitouch)
        vw, vh = vis(iw, ih); kk = ih / vh
        jx = (vw - 12 - 82) * kk; jy = (vh - 12 - 20) * kk
        touch(cdp, "touchStart", [{"x": sx + 48, "y": sy, "id": 0}, {"x": jx, "y": jy, "id": 1}])
        ys = []
        for _ in range(10):
            time.sleep(0.05)
            ys.append(state(page)["y"])
        s_jump = dict(state(page)); s_jump["y"] = min(ys)
        touch(cdp, "touchMove", [{"x": sx + 48, "y": sy, "id": 0}])   # lift finger 1, keep the stick
        time.sleep(0.6)
        s_after_jump = state(page)
        # attack button (finger 2) with the stick held
        ax = (vw - 12 - 30) * kk; ay = (vh - 12 - 32) * kk
        for i in range(shots["attack_taps"]):
            touch(cdp, "touchStart", [{"x": sx + 48, "y": sy, "id": 0}, {"x": ax, "y": ay, "id": 2}])
            time.sleep(0.08)
            touch(cdp, "touchMove", [{"x": sx + 48, "y": sy, "id": 0}])
            time.sleep(0.12)
            if i == 2:
                page.screenshot(path=f"{OUT}/{tag}_2_gameplay.png")
        time.sleep(shots.get("extra_walk", 0))
        s2 = state(page)
        page.screenshot(path=f"{OUT}/{tag}_3_gameplay.png")
        touch(cdp, "touchEnd", [])
        time.sleep(0.5)
        s3 = state(page)
        moved = s1["x"] - s0["x"]
        res = {"device": device, "query": query, "boot_s": round(boot, 1), "start": s0, "after_stick_1.2s": s1,
               "during_jump": s_jump, "after_attacks": s2, "after_release": s3,
               "moved_px": round(moved, 1), "touch_moves_player": moved > 30,
               "kept_walking_while_tapping_other_buttons": s2["x"] > s_after_jump["x"] + 30,
               "jumped": s_jump["y"] < s1["y"] - 2,
               "console_errors": errors[:10]}
        log(json.dumps(res, indent=1))
        results.append(res)
        b.close()

def vpt(iw, ih, vx, vy):
    vw, vh = vis(iw, ih); k = ih / vh
    return vx * k, vy * k

def run_gate(device, tag):
    """Touch-only Ember Dash test: spawn left of the R6 Breakable gate, push the stick (blocked), tap DASH,
    check the gate breaks and the player gets through; then open the pause map with the pause button."""
    with sync_playwright() as p:
        b = p.chromium.launch(executable_path="/usr/bin/google-chrome", headless=True,
            args=["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"])
        ctx = b.new_context(is_mobile=True, has_touch=True, **DEVICES[device])
        page = ctx.new_page()
        errors = []
        page.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)
        page.on("pageerror", lambda e: errors.append(str(e)))
        page.goto(BASE + "?level=R6_GateHall_A&abilities=all")
        s = wait_scene(page, "world", 180)
        time.sleep(1.5)
        s0 = state(page)
        iw = page.evaluate("innerWidth"); ih = page.evaluate("innerHeight")
        vw, vh = vis(iw, ih)
        cdp = ctx.new_cdp_session(page)
        sx, sy = iw * 0.12, ih * 0.75
        touch(cdp, "touchStart", [{"x": sx, "y": sy, "id": 0}])
        for i in range(1, 9):
            touch(cdp, "touchMove", [{"x": sx + i * 6, "y": sy, "id": 0}]); time.sleep(0.03)
        time.sleep(1.0)
        s_blocked = state(page)
        page.screenshot(path=f"{OUT}/{tag}_gate_before.png")
        dx, dy = vpt(iw, ih, vw - 12 - 24, vh - 12 - 134)
        touch(cdp, "touchStart", [{"x": sx + 48, "y": sy, "id": 0}, {"x": dx, "y": dy, "id": 1}])
        time.sleep(0.1)
        touch(cdp, "touchMove", [{"x": sx + 48, "y": sy, "id": 0}])
        time.sleep(0.25)
        page.screenshot(path=f"{OUT}/{tag}_gate_dash.png")
        time.sleep(1.2)
        s_after = state(page)
        touch(cdp, "touchEnd", [])
        time.sleep(0.4)
        page.screenshot(path=f"{OUT}/{tag}_gate_after.png")
        # pause button (top-right, Godot Button) -> pause menu with the map
        bx, by = vpt(iw, ih, vw - 32 + 13, 6 + 13)
        page.touchscreen.tap(bx, by)
        time.sleep(0.8)
        s_pause = state(page)
        page.screenshot(path=f"{OUT}/{tag}_pause_map.png")
        res = {"device": device, "test": "dash_gate_touch", "start": s0, "stick_held_1s": s_blocked, "after_dash": s_after,
               "blocked_by_gate": s_blocked["x"] - s0["x"] < 24, "passed_gate": s_after["x"] > s0["x"] + 60,
               "pause_map_opened": (s_pause or {}).get("scene") == "paused", "console_errors": errors[:10]}
        log(json.dumps(res, indent=1))
        results.append(res)
        b.close()

if __name__ == "__main__":
    run("iphone", "", "iphone", {"attack_taps": 6, "extra_walk": 2.5})
    run("ipad10", "", "ipad", {"attack_taps": 4, "extra_walk": 4.0})
    run("ipad10", "?debug=boss", "boss", {"attack_taps": 4, "extra_walk": 3.0})
    run_gate("iphone", "iphone")
    run_gate("ipad10", "ipad")
    json.dump(results, open(f"{OUT}/results.json", "w"), indent=1)
