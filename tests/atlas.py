# Reads the game's own textures for the preview pictures, downloading each once into art/ beside the game tables.
import csv,os,sys,time,urllib.error,urllib.request
from PIL import Image
D=os.path.dirname(os.path.abspath(sys.argv[2])); os.makedirs(D+'/art',exist_ok=True)
el={r['Name'].lower():r['ID'] for r in csv.DictReader(open(D+'/db/UiTextureAtlasElement.csv',encoding='utf8'))}
at={r['ID']:r for r in csv.DictReader(open(D+'/db/UiTextureAtlas.csv',encoding='utf8'))}
mem={}
for r in csv.DictReader(open(D+'/db/UiTextureAtlasMember.csv',encoding='utf8')): mem.setdefault(r['UiTextureAtlasElementID'],[]).append(r)
path={(r['FilePath']+r['FileName']).lower().replace('/','\\').rsplit('.',1)[0]:r['ID'] for r in csv.DictReader(open(D+'/db/ManifestInterfaceData.csv',encoding='utf8'))}
_c={}
def fetch(fd):
    q=urllib.request.Request(f'https://wago.tools/api/casc/{fd}?download&version=1.60.1.71542',headers={'User-Agent':'addon-tests'})
    for wait in (5,10,20,30,None):
        try: return urllib.request.urlopen(q,timeout=40).read()
        except urllib.error.HTTPError as e:
            if e.code!=429 or wait is None: raise
            time.sleep(max(wait,min(60,int(e.headers.get('Retry-After') or 0))))   # the site asks for a pause
def blp(fd):
    if fd in _c: return _c[fd]
    f=f'{D}/art/{fd}.blp'
    if not os.path.exists(f) or os.path.getsize(f)<100:
        open(f,'wb').write(fetch(fd))
    b=open(f,'rb').read()
    if b[8]==3:   # plain BGRA
        import struct
        w,h=struct.unpack('<II',b[12:20]); o=struct.unpack('<I',b[20:24])[0]; _c[fd]=Image.frombytes('RGBA',(w,h),b[o:o+w*h*4],'raw','BGRA')
    else: _c[fd]=Image.open(f).convert('RGBA')
    return _c[fd]
def info(name):
    ms=mem.get(el.get(name.lower()));
    if not ms: return None
    r=ms[-1]; return r,at[r['UiTextureAtlasID']]
def atlas(name):
    r,a=info(name); im=blp(a['FileDataID']); k=im.width/float(a['AtlasWidth'])
    return im.crop([int(float(r[c])*k) for c in('CommittedLeft','CommittedTop','CommittedRight','CommittedBottom')])
def size(name):
    r,a=info(name); w=int(r['OverrideWidth']) or int(r['Width']); h=int(r['OverrideHeight']) or int(r['Height']); return w,h
def file(p): return blp(path[p.lower().rsplit('.',1)[0] if p.lower().endswith(('.blp','.tga')) else p.lower()])
