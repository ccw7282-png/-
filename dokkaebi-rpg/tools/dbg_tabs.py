import os, time, threading, http.server, socketserver, functools
ROOT="/workspace/work/dokkaebi-rpg/build/web"
class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self,*a): pass
handler=functools.partial(Quiet,directory=ROOT); socketserver.TCPServer.allow_reuse_address=True
httpd=socketserver.TCPServer(("127.0.0.1",8144),handler); threading.Thread(target=httpd.serve_forever,daemon=True).start()
from playwright.sync_api import sync_playwright
logs=[]
with sync_playwright() as p:
    b=p.chromium.launch(headless=True,args=["--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--ignore-gpu-blocklist","--enable-webgl"])
    pg=b.new_page(viewport={"width":1280,"height":720})
    pg.on("console", lambda m: logs.append(f"[{m.type}] {m.text[:400]}"))
    pg.on("pageerror", lambda e: logs.append(f"[pageerror] {str(e)[:400]}"))
    pg.goto("http://127.0.0.1:8144/index.html", wait_until="load"); pg.wait_for_selector("canvas",timeout=30000); time.sleep(11)
    pg.mouse.click(640,546); time.sleep(3)
    pg.mouse.click(1072,38); time.sleep(0.8)
    pg.mouse.click(371,60); time.sleep(0.6); pg.screenshot(path="/workspace/work/dokkaebi-rpg/tools/shots/dbg_tab1.png")
    logs.append("--- tab codex ---")
    pg.mouse.click(521,60); time.sleep(1.0); pg.screenshot(path="/workspace/work/dokkaebi-rpg/tools/shots/dbg_tab2.png")
    logs.append("--- tab outfit ---")
    pg.mouse.click(671,60); time.sleep(1.0); pg.screenshot(path="/workspace/work/dokkaebi-rpg/tools/shots/dbg_tab3.png")
    logs.append("--- tab shop ---")
    pg.mouse.click(821,60); time.sleep(1.0); pg.screenshot(path="/workspace/work/dokkaebi-rpg/tools/shots/dbg_tab4.png")
    b.close()
for l in logs:
    if "deleteVertexArray" in l or "WebGL: INVALID_OPERATION: delete" in l: continue
    print(l)
