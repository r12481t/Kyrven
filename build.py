import json,sys,re
code=open('code.html').read()
aud=json.load(open('audio.json'))
obj='{ '+', '.join('%s: "%s"'%(k,v) for k,v in aud.items())+' }'
out=code.replace('/*__AUDIO__*/{}',obj)
release = len(sys.argv)>1 and sys.argv[1]=='release'
if release:
    for old,new in [('  window.__rw = L;\n',''),('w === "h" && (this.debug = !this.debug), ',''),
        ('      <div class="setrow"><span>Hurtboxes</span><div class="seg" id="sDbg"><button data-v="0">Off</button><button data-v="1">On</button></div></div>\n',''),
        (', segBind("sDbg", (v) => L.debug = v === "1")',''),(', setSeg("sDbg", L.debug ? 1 : 0);',';')]:
        assert out.count(old)==1, old[:60]
        out=out.replace(old,new)
open('index.html' if release else 'dev.html','w').write(out)
print(len(out))
