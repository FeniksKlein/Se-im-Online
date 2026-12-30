import sys,json,threading,http.server,base64
from playwright.sync_api import sync_playwright
class Q(http.server.SimpleHTTPRequestHandler):
    def translate_path(s,p):
        p=p.split('?')[0]
        return '/home/claude/oz'+p if p in('/bos3.html','/yard.js') else '/home/claude/se-im-online'+p
    def log_message(s,*a): pass
sv=http.server.ThreadingHTTPServer(('127.0.0.1',0),Q); PT=sv.server_address[1]; threading.Thread(target=sv.serve_forever,daemon=True).start()
def calis(isler,q=.86):
    with sync_playwright() as p:
        b=p.chromium.launch(channel='chrome',args=['--no-sandbox']); g=b.new_page(viewport={'width':1100,'height':1200})
        g.on('pageerror',lambda e:print('HATA',e)); g.on('console',lambda m:print(m.text)); g.goto(f'http://127.0.0.1:{PT}/bos3.html')
        for ad,w,h,js in isler:
            r=g.evaluate("async([w,h,js,q])=>{const c=document.createElement('canvas');c.style.cssText=`width:${w}px;height:${h}px`;document.body.innerHTML='';document.body.append(c);await KRK.katman();await (new Function('c','return (async()=>{'+js+'})()'))(c);return c.toDataURL('image/webp',q)}",[w,h,js,q])
            open(ad,'wb').write(base64.b64decode(r.split(',')[1]))
        b.close()
