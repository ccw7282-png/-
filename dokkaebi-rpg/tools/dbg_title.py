import time, threading, http.server, socketserver, functools
ROOT="/workspace/work/dokkaebi-rpg/build/web"
class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self,*a): pass
handler=functools.partial(Quiet,directory=ROOT); socketserver.TCPServer.allow_reuse_address=True
httpd=socketserver.TCPServer(("127.0.0.1",8145),handler); threading.Thread(target=httpd.serve_forever,daemon=True).start()
from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    b=p.chromium.launch(headless=True,args=["--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--ignore-gpu-blocklist","--enable-webgl"])
    pg=b.new_page(viewport={"width":1280,"height":720})
    pg.goto("http://127.0.0.1:8145/index.html", wait_until="load"); pg.wait_for_selector("canvas",timeout=30000); time.sleep(10)
    pg.screenshot(path="/workspace/work/dokkaebi-rpg/tools/shots/dbg_title.png")
    b.close()
