import time, sys
sys.path.insert(0, '/workspace/roguelite/tools')
from web_test import *
with sync_playwright() as p:
    b = p.chromium.launch(executable_path="/usr/bin/google-chrome", headless=True,
        args=["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"])
    ctx = b.new_context(is_mobile=True, has_touch=True, **DEVICES["ipad10"])
    page = ctx.new_page()
    page.goto(BASE + "?debug=sanctum")
    s = wait_scene(page, "tap"); tap_btn(page, s)
    s = wait_scene(page, "title"); tap_btn(page, s)
    wait_scene(page, "sanctum"); time.sleep(0.5)
    page.screenshot(path=f"{OUT}/ipad_sanctum.png")
    # portrait check on phone
    ctx2 = b.new_context(is_mobile=True, has_touch=True, viewport={"width": 390, "height": 844}, device_scale_factor=2, user_agent=UA)
    pg = ctx2.new_page(); pg.goto(BASE); wait_scene(pg, "tap"); time.sleep(0.5)
    pg.screenshot(path=f"{OUT}/iphone_portrait.png")
    b.close()
print("ok")
