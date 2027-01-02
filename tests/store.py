# The pictures for the CurseForge page, drawn from the addon's real layout with one made-up character:
#   python tests/test_easypvp.py EasyPvP data/db --part=store
# The title leaves the version out, so a release does not make them old.
import os, random
OUT='curseforge/images'; os.makedirs(OUT,exist_ok=True)
RANKS='Scout,Grunt,Sergeant,Senior Sergeant,First Sergeant,Stone Guard,Blood Guard,Legionnaire,Centurion,Champion,Lieutenant General,General,Warlord,High Warlord'.split(',')
ME='C_AddOns={GetAddOnMetadata=function() end} class="SHAMAN" '+' '.join(f'PVP_RANK_{k+5}_0="{n}"' for k,n in enumerate(RANKS))+r''' server=1798128000 C_DateAndTime.GetSecondsUntilWeeklyReset=function() return 432000 end
prog.renownLevel=8 prog.renownReputationEarned=640 prog.renownLevelThreshold=1950 prog.currentWeekProgressiveMaxLevel=12 prog.weekNumber=7 for i=1,6 do qdone[i]=true end qlog[7]={17,25}
honor=7800 money=412300 bag={[20558]=12,[20559]=22,[274895]=14,[20560]=6} banked={[20558]=5}
'''
def save(L,name,roots=('EasyPvPPanel',),width=1100):
    check_layout(L); f=f'{OUT}/{name}.png'; render(L,list(roots),f,bg=(24,22,20))
    im=Image.open(f).convert('RGB'); px=im.load(); bg=px[0,0]          # an even margin of 16 around the window
    from PIL import ImageChops
    x0,y0,x1,y1=ImageChops.difference(im,Image.new('RGB',im.size,bg)).getbbox()
    im=im.crop((max(0,x0-16),max(0,y0-16),min(im.width,x1+16),min(im.height,y1+16)))
    if im.width>width: im=im.resize((width,round(im.height*width/im.width)),Image.LANCZOS)
    im.save(f'{OUT}/{name}.jpg',quality=92,subsampling=0,optimize=True); os.remove(f)      # a palette PNG loses the greens
random.seed(8); ms=[]
for i in range(26):
    bg=random.choice(['Arathi Basin','Arathi Basin','Warsong Gulch','Darkspear Islands','Alterac Valley']); w=random.random()<.58
    ms.append((1798128000-int((26-i)*22000+random.random()*9000),bg,'win' if w else 'loss',0 if bg=='Alterac Valley' else 150 if w else 35,random.randint(120,420),random.randint(300,1150),random.randint(2,24),random.randint(560,1500)))
HIST='NS.db.history["Me-Realm"]={'+','.join(f'{{t={t},bg="{b}",res="{r}",rank={k},rep={p},honor={h},kills={q},len={l}}}' for t,b,r,k,p,h,q,l in ms)+'} NS.db.records["Me-Realm"]={w=64,l=51} '
STAT='C_Item.GetItemStats=function(l) return {ITEM_MOD_STAMINA_SHORT=10+(tonumber(tostring(l):match("%d%d%d%d%d+")) or 0)%9,RESISTANCE0_NAME=100} end '
GEAR='hp,mp,ap,sp,heal,crit,armor=4630,5340,{310,0,0},148,390,{9,5,14.2},4820 trees={{"Elemental",5},{"Enhancement",5},{"Restoration",41}} '+' '.join(f'wear({s},"{k}",{e})' for s,k,e in ((1,'HEAD',1503),(2,'NECK','""'),(3,'SHOULDER',2486),(15,'CLOAK',1889),(5,'CHEST',1891),(9,'WRIST',905),(10,'HAND',2617),(7,'LEGS',1503),(8,'FEET','""'),(16,'WEAPONMAINHAND',2505),(17,'SHIELD',1886)))+' '
def me(extra='',db=None): return boot(db,FULL+MARKITEMS+ME+extra)
L=me(STAT); L.execute(HIST+'NS.TogglePanel("Rank") prog.renownReputationEarned=940 tick(2)'); save(L,'overview')
L.execute('NS.TogglePanel("Weekly") tick(1)'); save(L,'weekly')
L.execute('NS.TogglePanel("Road to 14") tick(1)'); save(L,'road-to-14')
L.execute('NS.TogglePanel("Rewards","next") tick(2)'); save(L,'next-upgrade')
L.execute('NS.TogglePanel("Rewards","epic") tick(1)'); save(L,'rewards')
L.execute('NS.TogglePanel("History") tick(1)'); save(L,'history')
L=me(ENCH+STATS+GEAR); L.execute('NS.TogglePanel("Gear","enchants") tick(1)'); save(L,'enchants')
L=me(); L.execute('wid[7467]={leftBarValue=900,rightBarValue=760,leftBarMax=2000} '+AB+' pois={[1610]=38,[1616]=30,[1620]=23,[1626]=20,[1631]=35} tick(1) pois[1610]=nil pois[1613]=39 tick(14) pois[1620]=nil pois[1623]=24 pois[1626]=nil pois[1627]=17 tick(9)'); save(L,'battleground-box',('EasyPvPStatus','EasyPvPInfo'),800)
print('store pictures saved in',OUT)
