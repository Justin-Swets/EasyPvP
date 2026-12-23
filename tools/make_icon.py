# Draws the EasyPvP icon: crossed swords over a red and blue split shield, in the gold frame the Easy addons use.
from PIL import Image, ImageDraw, ImageFilter
S=1024
def grad(a,b):
    g=Image.new('RGBA',(1,S)); [g.putpixel((0,y),tuple(int(a[i]+(b[i]-a[i])*y/S) for i in range(3))+(255,)) for y in range(S)]; return g.resize((S,S))
im=grad((46,14,40),(190,62,38))
glow=Image.new('RGBA',(S,S),(0,0,0,0)); ImageDraw.Draw(glow).ellipse((190,210,834,854),fill=(255,190,90,170))
im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(90)))
def shield(m):
    p=[(512,512-300*m)]
    import math
    pts=[(-270,-215),(0,-285),(270,-215),(262,30),(190,190),(0,320),(-190,190),(-262,30)]
    return [(512+x*m,520+y*m) for x,y in pts]
d=ImageDraw.Draw(im)
d.polygon(shield(1.13),fill=(40,24,14)); d.polygon(shield(1.06),fill=(226,176,72))
mask=Image.new('L',(S,S),0); ImageDraw.Draw(mask).polygon(shield(.92),fill=255)
half=Image.new('RGBA',(S,S),(38,92,190,255)); hd=ImageDraw.Draw(half); hd.rectangle((512,0,S,S),fill=(186,30,34)); hd.rectangle((503,0,521,S),fill=(226,176,72))
im.paste(half,(0,0),mask)
def sword():
    s=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(s); o=(28,18,20)
    d.polygon([(512,40),(576,130),(576,720),(448,720),(448,130)],fill=o)
    d.polygon([(512,66),(512,712),(462,712),(462,138)],fill=(246,248,252)); d.polygon([(512,66),(562,138),(562,712),(512,712)],fill=(166,178,196))
    d.rounded_rectangle((352,696,672,784),30,fill=o); d.rounded_rectangle((366,710,658,770),22,fill=(240,190,80))
    d.rectangle((466,780,558,900),fill=o); d.rectangle((480,780,544,896),fill=(112,62,34))
    d.ellipse((446,880,578,1004),fill=o); d.ellipse((462,894,562,990),fill=(240,190,80)); return s
for a in (45,-45): im.alpha_composite(sword().rotate(a,Image.BICUBIC))
d=ImageDraw.Draw(im)
for i,c in ((0,(40,24,14)),(14,(150,100,40)),(34,(232,186,92)),(54,(110,70,28))): d.rounded_rectangle((i,i,S-1-i,S-1-i),70,outline=c,width=22)
im=im.resize((64,64),Image.LANCZOS); im.putalpha(255)
im.save('EasyPvP/Media/EasyPvPIcon.tga'); im.resize((384,384),Image.NEAREST).save('tools/icon_preview.png')
