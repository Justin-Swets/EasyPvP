import sys, csv, os, re, json
from lupa.lua51 import LuaRuntime
A, DB = sys.argv[1], sys.argv[2]
STUB = r'''
clock, server = 100, 1000100
printed, frames, world, pois, flags = {}, {}, {inside=false}, {}, {}
side = "Horde"
secretmode = false
SECRET = setmetatable({}, {__eq=function() error("secret compare") end})
function issecretvalue(v) return rawequal(v, SECRET) end
function GetTime() return clock end
function GetServerTime() return math.floor(server) end
function time() return math.floor(server) end
function adv(n) clock = clock + n; server = server + n end
UISpecialFrames, SlashCmdList = {}, {}
tinsert = table.insert
function strtrim(s) return (s:match("^%s*(.-)%s*$")) end
DEFAULT_CHAT_FRAME = { AddMessage=function(_, m) printed[#printed+1]=m end }
combat=false
function InCombatLockdown() return combat end
local M = {}
-- strict: only widget methods that exist in the game
for n in ([[SetMovable EnableMouse EnableMouseWheel SetClampedToScreen RegisterForDrag SetWordWrap SetShadowOffset SetShadowColor SetHitRectInsets AddMaskTexture
 SetFrameStrata SetFrameLevel RegisterForClicks SetHighlightTexture StartMoving SetOwner AddLine AddDoubleLine]]):gmatch("%S+") do M[n]=function() end end
local function guard(o, what) assert(not (combat and o.protected), "ACTION BLOCKED in combat: "..what) end
local function protect(o) while o and not o.protected do o.protected=true; for _,p in ipairs(o.pts) do protect(p[2]) end o=o.parent end end
function M:StopMovingOrSizing() guard(self,"StopMoving") end
function M:SetSize(w,h) guard(self,"SetSize"); assert(type(w)=="number" and type(h)=="number"); self.w,self.h=w,h end
function M:SetWidth(w) guard(self,"SetWidth"); self.w=w end
function M:SetPoint(p,...) guard(self,"SetPoint"); local a={...}
 local rel,rp,x,y=self.parent,p,0,0
 if type(a[1])=="table" then rel=a[1]; if type(a[2])=="string" then rp,x,y=a[2],a[3] or 0,a[4] or 0 else x,y=a[2] or 0,a[3] or 0 end
 elseif type(a[1])=="number" then x,y=a[1],a[2] end
 for i=#self.pts,1,-1 do if self.pts[i][1]==p then table.remove(self.pts,i) end end
 self.pts[#self.pts+1]={p,rel,rp,x,y}; if self.protected then protect(rel) end end
function M:ClearAllPoints() guard(self,"ClearAllPoints"); self.pts={} end
function M:SetAllPoints(o) o=o or self.parent; self.pts={{"TOPLEFT",o,"TOPLEFT",0,0},{"BOTTOMRIGHT",o,"BOTTOMRIGHT",0,0}} end
function M:GetPoint() local p=self.pts[1]; return p[1],p[2],p[3],p[4],p[5] end
function M:SetText(t) assert(type(t)=="string" or type(t)=="number", "SetText "..type(t)); assert(self.font or not self.isText,"no font"); self.text=tostring(t) end
function M:SetFont(f,s) assert(type(f)=="string"); self.font=s end
function M:SetJustifyH(j) self.just=j end
function M:SetTextColor(r,g,b) self.color={r,g,b,1} end
function M:SetVertexColor(r,g,b,a) self.color={r,g,b,a or 1} end
function M:SetColorTexture(r,g,b,a) self.color={r,g,b,a or 1}; self.tex="flat" end
function M:SetAlpha(a) self.alpha=a end
function M:SetTexture(t) self.tex=t self.atlas=nil if type(t)=='string' then textures[t]=true end end
textures={}
function M:SetTexCoord(a,b,c,d) assert(type(a)=="number" and d); self.tc={a,b,c,d} end
function M:SetAtlas(a) assert(type(a)=="string"); atlases[a]=true; self.atlas=a self.tex=nil end
function M:SetDesaturated(v) self.desat=v end
function M:SetStatusBarTexture(t) assert(self.kind=="StatusBar"); self.sbtex=t end
function M:SetMinMaxValues() assert(self.kind=="StatusBar") end
function M:SetStatusBarColor(r,g,b) assert(self.kind=="StatusBar" and b); self.sbcol={r,g,b} end
function M:SetValue(v) assert(self.kind=="StatusBar" and type(v)=="number" and v==v); self.value=v end
function M:SetNormalFontObject(f) assert(self.kind=="Button" and type(f)=="string") end
M.SetHighlightFontObject=M.SetNormalFontObject
function M:SetChecked(v) assert(self.kind=="CheckButton"); self.checked=v end
atlases={}
function M:LockHighlight() self.lock=true end function M:UnlockHighlight() self.lock=false end
function M:SetHyperlink(l) assert(type(l)=='string') end
function M:SetItemByID(id) assert(items[id]); self.item=id end
function M:SetAttribute(k,v) guard(self,"SetAttribute"); self.attr[k]=v end
function M:Show() guard(self,"Show"); if not self.shown then self.shown=true; if self.s.OnShow then self.s.OnShow(self) end end
 for _,c in ipairs(self.kids) do if c.shown and c.s.OnShow then c.s.OnShow(c) end end end
local function gone(o) if o.s.OnHide then o.s.OnHide(o) end for _,c in ipairs(o.kids) do if c.shown then gone(c) end end end
function M:Hide() guard(self,"Hide"); local was=self.shown; self.shown=false; if was then gone(self) end end
function M:GetLeft() return SOLVE(self,1) end function M:GetBottom() return SOLVE(self,4) end
function M:IsShown() return self.shown end
function M:IsVisible() local o=self while o do if not o.shown then return false end o=o.parent end return true end
function M:GetWidth() return self.w or 140 end function M:GetHeight() return self.h or 20 end
function M:SetScript(k,f) self.s[k]=f end
function M:HookScript(k,f) local o=self.s[k]; self.s[k]=function(...) if o then o(...) end f(...) end end
function M:RegisterEvent(e) self.ev[e]=true end
function M:UnregisterEvent(e) self.ev[e]=nil end
all={}
local function W(parent,kind) local o=setmetatable({s={},ev={},pts={},kids={},attr={},shown=true,parent=parent,kind=kind,n=#all},{__index=M}); all[#all+1]=o; if parent and parent.kids then table.insert(parent.kids,o) end return o end
function M:CreateTexture(_,layer,_,lv) local t=W(self,"tex"); t.layer,t.lv=layer or "ARTWORK",lv or 0; return t end
function M:CreateMaskTexture() return W(nil,"mask") end
function M:CreateFontString() local t=W(self,"text"); t.isText=true; return t end
UIParent=W(nil,"root")
GameFontNormal={GetFont=function() return "Fonts\\FRIZQT__.TTF",12,"" end}
SOUNDKIT={IG_CHARACTER_INFO_TAB=1,IG_MAINMENU_OPTION_CHECKBOX_ON=2} function PlaySound(k) assert(k) end
C_Minimap={GetPOITextureCoords=function(i) local x,y=i%14*18,math.floor(i/14)*18 return x/256,(x+18)/256,y/512,(y+18)/512 end}
function PanelTemplates_SelectTab(t) t.sel=true end function PanelTemplates_DeselectTab(t) t.sel=false end
date=os.date
honor=1000 hks=5
function M:GetFrameLevel() return self.lvl or 1 end function M:SetFrameLevel(n) self.lvl=n end
leader=false sent={} locked=true LE_PARTY_CATEGORY_INSTANCE=2 function IsInGroup(c) return c==2 end
function UnitIsGroupLeader(u,c) assert(u=='player' and c==2) return leader end
function wipe(t) for k in pairs(t) do t[k]=nil end return t end build='1' function GetBuildInfo() return '1.60.1',build end
C_ChatInfo={InChatMessagingLockdown=function() return locked end, SendChatMessage=function(t,c) if refuse then fire('ADDON_ACTION_BLOCKED','EasyPvP','SendChatMessage()') return end sent[#sent+1]=c..' '..t end}
C_AddOns={GetAddOnMetadata=function() return 'v2.3.0' end}
C_CurrencyInfo={GetCurrencyInfo=function(id) assert(id==1792); return {quantity=honor,maxQuantity=25000,iconFileID=HONORICON} end}
function GetPVPSessionStats() return hks end
level=60 function UnitLevel() return level end
items, bag, banked, money, vendor = {}, {}, {}, 0, {}
class="WARRIOR" function UnitClass() return "x",class end
function GetMoney() return money end
C_Item={GetItemInfoInstant=function(id) local i=items[id]; if not i then return end return id,"",i.kind,i.slot,i.icon,i.class,i.sub end,
 GetItemInfo=function(id) local i=items[id]; if i and i.loaded~=false then return i.name,"|Hitem:"..id.."|h",i.q,i.ilvl,i.req end end,
 RequestLoadItemDataByID=function(id) assert(items[id]); asked[id]=true end, GetItemCount=function(id,bank) return (bag[id] or 0)+(bank and banked[id] or 0) end,
 GetItemIconByID=function(id) return items[id].icon end, GetItemQualityColor=function(q) local c=({[0]={.6,.6,.6},{1,1,1},{.12,1,0},{0,.44,.87},{.64,.21,.93}})[q] return c[1],c[2],c[3] end}
C_MerchantFrame={GetItemInfo=function(i) local v=vendor[i]; return {price=v.money or 0,stackCount=v.n or 1} end}
function GetMerchantNumItems() return #vendor end function GetMerchantItemID(i) return vendor[i].id end
function GetMerchantItemCostInfo(i) return #(vendor[i].cost or {}) end
function GetMerchantItemCostItem(i,j) local c=vendor[i].cost[j]; return 1,c[1],c[2] end
UiMapPoint={CreateFromCoordinates=function(m,x,y) assert(x<1 and y<1) return {m,x,y} end}
quests, qdone, qlog, asked = {}, {}, {}, {}
C_DateAndTime={GetSecondsUntilWeeklyReset=function() return 100000 end}
C_QuestLog={IsQuestFlaggedCompleted=function(id) return qdone[id-96911] or false end, IsOnQuest=function(id) return qlog[id-96911]~=nil end,
 ReadyForTurnIn=function(id) local q=qlog[id-96911]; return q and q[1]>=q[2] end, RequestLoadQuestByID=function(id) asked[id]=true end,
 GetQuestObjectives=function(id) local q=qlog[id-96911] or quests[id-96911]; return q and {{text=q[1].."/"..q[2].." "..(q[3] or "Things"),numFulfilled=q[1],numRequired=q[2]}} or {} end,
 GetQuestRewardCurrencies=function(id) local q=quests[id-96911]; return q and {{currencyID=1792,totalRewardAmount=300},{currencyID=3468,totalRewardAmount=q[4]}} or {} end}
timers={}
C_Timer={After=function(n,f) timers[#timers+1]={clock+n,f} end}
function IsShiftKeyDown() return shift end
function UnitName() return "Me" end
function GetRealmName() return "Realm" end
local backdrop={SetBackdrop=function(o,b) o.bd=b end,SetBackdropColor=function(o,r,g,b,a) assert(b) o.bdc={r,g,b,a or 1} end,SetBackdropBorderColor=function(o,r,g,b,a) assert(b) o.bde={r,g,b,a or 1} end}
local function label(o,size,font) local t=W(o,"text"); t.isText=true t.font=size t.just="CENTER" t.color=font; t:SetPoint("CENTER",0,0) return t end
TEMPLATES={
 BackdropTemplate=function(f) for k,v in pairs(backdrop) do f[k]=v end end,
 InsetFrameTemplate=function() end,
 SecureActionButtonTemplate=function(f) protect(f) end,
 UIPanelButtonTemplate=function(f) f.SetText=function(o,t) o.lab=o.lab or label(o,10,{1,.82,0,1}); o.lab.text=t end end,
 UICheckButtonTemplate=function(f) end,
 PanelTabButtonTemplate=function(f) f.h=32; f.SetText=function(o,t) o.lab=o.lab or label(o,10,{1,.82,0,1}); o.lab.text=t; o.w=math.max(72,#t*5.6+20) end end,
 PortraitFrameTemplate=function(f)
  local c=W(f,"Frame"); f.PortraitContainer=c; c:SetSize(1,1) c:SetPoint("TOPLEFT",0,0)
  c.portrait=c:CreateTexture(nil,"OVERLAY"); c.portrait:SetSize(62,62) c.portrait:SetPoint("TOPLEFT",-5,7)
  local t=label(f,12,{1,.82,0,1}); t:ClearAllPoints() t:SetPoint("TOP",0,-5)
  f.SetTitle=function(_,x) assert(type(x)=="string") t.text=x end
  f.SetPortraitAtlasRaw=function(_,a) c.portrait:SetAtlas(a) end f.SetPortraitToAsset=function(_,a) c.portrait:SetTexture(a) end end }
function CreateFrame(kind,name,parent,tmpl) local f=W(parent,kind); f.tmpl=tmpl; frames[#frames+1]=f; if name then _G[name]=f end
 if tmpl then for t in tmpl:gmatch("[^, ]+") do assert(TEMPLATES[t],"no template "..t)(f) end end return f end
Minimap, GameTooltip = W(), W()
function fire(e, ...) for _,f in ipairs(frames) do if f.ev[e] and f.s.OnEvent then f.s.OnEvent(f,e,...) end end end
function tick(n) for i=1,n*2 do adv(0.5); for i=#timers,1,-1 do if timers[i][1]<=clock then table.remove(timers,i)[2]() end end for _,f in ipairs(frames) do if f.s.OnUpdate and f.shown then f.s.OnUpdate(f,0.5) end end end end
function UnitFactionGroup() return side end
function UnitSex() return 2 end
function GetText(k) return _G[k] end
PVP_RANK_0_NAME, PVP_RANK_5_0, PVP_RANK_6_0, PVP_RANK_18_0 = "Civilian","Scout","Grunt","High Warlord"
FACTION_STANDING_LABEL4, FACTION_STANDING_LABEL6, FACTION_STANDING_LABEL8 = "Neutral","Honored","Exalted"
CUM = {[0]=0,750,1650,2700,3900}
prog = {renownLevel=1,renownReputationEarned=300,renownLevelThreshold=900,maxLevel=14,currentWeekProgressiveMaxLevel=3,previousWeekProgressiveMaxLevel=2,weekNumber=3}
C_MajorFactions = {GetMajorFactionProgressionInfo=function(id) assert(id==2800); return prog end, GetTotalReputationForRenownLevel=function(_,l) return CUM[l] end}
reps = {[889]={name="Warsong Outriders",reaction=6,currentReactionThreshold=9000,nextReactionThreshold=21000,currentStanding=12000},
        [510]={name="The Defilers",reaction=8,currentReactionThreshold=42000,nextReactionThreshold=42000,currentStanding=42500}}
C_Reputation = {GetFactionDataByID=function(id) return reps[id] end}
function IsInInstance() return world.inside, world.inside and "pvp" or "none" end
function GetInstanceInfo() return "x","pvp",0,"",0,0,false,world.id or 0 end
C_AreaPoiInfo = {GetAreaPOIForMap=function(m) askedMap=m; local t={} for id in pairs(pois) do t[#t+1]=id end return t end,
 GetAreaPOIInfo=function(m,id) return {name=nil,textureIndex=secretmode and SECRET or pois[id]} end}
wid={}
local function get(id) return wid[id] end
C_UIWidgetManager={GetIconAndTextWidgetVisualizationInfo=get,GetDoubleStateIconRowVisualizationInfo=get,GetDoubleStatusBarWidgetVisualizationInfo=get}
function di(a,h,sa,sh) local function i(c) return {{iconState=1,state2Tooltip="Alliance has captured Ruins"},{iconState=c and 1 or 0,state2Tooltip=""}} end
 wid[7860]={leftIcons=i(a),rightIcons=i(h)} wid[7467]={leftBarValue=sa,rightBarValue=sh,leftBarMax=2000} end
function said() return table.concat(printed,"\n"):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","") end
C_Map=C_Map or {} C_Map.CanSetUserWaypointOnMap=function() return waypoints end C_Map.SetUserWaypoint=function(p) waypoint=p end
'''
ORDER=[l.strip() for l in open(f'{A}/EasyPvP.toc',encoding='utf8') if l.strip().endswith('.lua')]
def _items():
    I=load_items(); slot={'0':'','1':'HEAD','2':'NECK','3':'SHOULDER','5':'CHEST','6':'WAIST','7':'LEGS','8':'FEET','9':'WRIST','10':'HAND','11':'FINGER','12':'TRINKET','13':'WEAPON','14':'SHIELD','15':'RANGED','16':'CLOAK','17':'2HWEAPON','18':'BAG','19':'TABARD','20':'ROBE','21':'WEAPONMAINHAND','22':'WEAPONOFFHAND','23':'HOLDABLE','26':'RANGEDRIGHT'}
    names=dict(HEAD='Head',NECK='Neck',SHOULDER='Shoulder',CHEST='Chest',WAIST='Waist',LEGS='Legs',FEET='Feet',WRIST='Wrist',HAND='Hands',FINGER='Finger',TRINKET='Trinket',WEAPON='One-Hand',SHIELD='Off Hand',RANGED='Ranged',CLOAK='Back',BAG='Bag',TABARD='Tabard',ROBE='Chest',WEAPONMAINHAND='Main Hand',WEAPONOFFHAND='Off Hand',HOLDABLE='Held In Off-hand',RANGEDRIGHT='Ranged'); names['2HWEAPON']='Two-Hand'
    out=[f'INVTYPE_{k}="{v}"' for k,v in names.items()]+['HONORICON=132147','FACTION_STANDING_LABEL5="Friendly" FACTION_STANDING_LABEL6="Honored" FACTION_STANDING_LABEL7="Revered" FACTION_STANDING_LABEL8="Exalted"']
    for i,x in I.items(): out.append(f'items[{i}]={{name={json.dumps(x["Display_lang"])},slot="{"INVTYPE_"+slot[x["InventoryType"]] if x["InventoryType"]!="0" else ""}",icon={x["icon"]},class={x["c"]},sub={x["s"]},kind={json.dumps(x["kind"])},q={x["OverallQualityID"]},ilvl={x["ItemLevel"]},req={x["RequiredLevel"]}}}')
    return '\n'.join(out)
def load_items():
    ids=set(re.findall(r'\b\d{5,6}\b',open(f'{A}/RewardData.lua',encoding='utf8').read()+open(f'{A}/Rewards.lua',encoding='utf8').read()))
    rd=lambda t: csv.DictReader(open(f'{DB}/{t}.csv',encoding='utf8'))
    sub={(r['ClassID'],r['SubClassID']):r['VerboseName_lang'] or r['DisplayName_lang'] for r in rd('ItemSubClass')}
    I={r['ID']:dict(r) for r in rd('ItemSparse') if r['ID'] in ids}
    for r in rd('Item'):
        if r['ID'] in I: I[r['ID']].update(c=r['ClassID'],s=r['SubclassID'],icon=r['IconFileDataID'],kind=sub.get((r['ClassID'],r['SubclassID']),''))
    return I
ITEMS=_items()
def boot(db=None, pre=''):
    L=LuaRuntime(unpack_returned_tuples=True); L.execute(STUB); L.globals().SOLVE=lambda o,k: (lambda r: None if not r else r[0] if k==1 else 900-r[3])(solve(o,{}))
    L.execute(ITEMS)
    if db: L.execute(db)
    L.execute(pre)
    L.execute('NS={}'); load=L.eval('function(src,n) local f=assert(loadstring(src,n)); f("EasyPvP",NS) end')
    for f in ORDER: load(open(f'{A}/{f}',encoding='utf8').read(),'@'+f)
    L.execute('fire("ADDON_LOADED","EasyPvP") fire("PLAYER_ENTERING_WORLD",true,false)')
    return L
import re
from PIL import Image, ImageDraw, ImageFont
_f={}
S_=os.path.dirname(DB)                       # where game art for the previews and the game's font were put
FRIZ=os.path.join(S_,'art','friz.ttf'); FRIZ=FRIZ if os.path.exists(FRIZ) else 'C:/Windows/Fonts/arial.ttf'
def font(sz):
    k=round(sz*4)
    if k not in _f: _f[k]=ImageFont.truetype(FRIZ,k)
    return _f[k]
plain=lambda t: re.sub(r'\|c[0-9a-f]{8}|\|r','',t)
WIDER=1.09                                    # the game draws text up to 8% wider than the font says (measured on a screenshot)
def tw(o): return font(o.font).getlength(plain(o.text or ''))/4*WIDER+1
def visible(o):
    while o is not None:
        if not o.shown: return False
        o=o.parent
    return True
def solve(o,C):
    if o.n in C: return C[o.n]
    if o.kind=='root': C[o.n]=(0,0,1600,900); return C[o.n]
    C[o.n]=None; ex,ey={},{}                 # x right, y down
    for p in o.pts.values():
        r=solve(p[2],C)
        if not r: continue
        fx=0 if 'LEFT' in p[3] else 1 if 'RIGHT' in p[3] else .5; fy=0 if 'TOP' in p[3] else 1 if 'BOTTOM' in p[3] else .5
        x,y=r[0]+(r[2]-r[0])*fx+p[4], r[1]+(r[3]-r[1])*fy-p[5]
        ex['l' if 'LEFT' in p[1] else 'r' if 'RIGHT' in p[1] else 'c']=x
        ey['t' if 'TOP' in p[1] else 'b' if 'BOTTOM' in p[1] else 'c']=y
    w=o.w or (tw(o) if o.isText else 0); h=o.h or (o.font*1.1 if o.isText else 0)
    def axis(e,a,b,s):
        if a in e and b in e: return e[a],e[b]
        if a in e: return e[a],e[a]+s
        if b in e: return e[b]-s,e[b]
        return e.get('c',0)-s/2,e.get('c',0)+s/2
    x0,x1=axis(ex,'l','r',w); y0,y1=axis(ey,'t','b',h); C[o.n]=(x0,y0,x1,y1) if o.pts and len(o.pts) else None
    return C[o.n]
def texts(L):
    C={}; out=[]
    for o in L.globals().all.values():
        if o.isText and o.text and visible(o):
            r=solve(o,C)
            if r: out.append((o,r))
    return out,C
def text(L):
    """every visible line, texts of one frame at one height joined with ' | '"""
    g={}
    for o,r in texts(L)[0]: g.setdefault((o.parent.n,round((r[1]+r[3])/8)),[]).append((r[0],plain(o.text)))
    return '\n'.join(' | '.join(t for _,t in sorted(v)) for v in g.values())+'\n'
def check_layout(L):
    """no text may leave its window's cards, or run into another text"""
    ts,C=texts(L); boxes=[]
    for o,r in ts:
        w=tw(o); x0=r[2]-w if o.just=='RIGHT' else r[0] if o.just=='LEFT' else (r[0]+r[2]-w)/2
        room=r[2]-r[0]
        assert w<=room+1.5, f'cut off: {plain(o.text)!r} needs {w:.0f}, has {room:.0f}'
        p=solve(o.parent.parent if o.parent.kind=='CheckButton' else o.parent,C); b=(x0,r[1]+1,x0+w,r[3]-1)
        assert b[0]>=p[0]-.5 and b[2]<=p[2]+.5-(4 if 'Inset' in (o.parent.tmpl or '') else 0) and b[1]>=p[1]-1 and b[3]<=p[3]+1, f'outside its frame: {plain(o.text)!r} {b} {p}'
        for q,c in boxes:
            assert b[2]<=c[0] or c[2]<=b[0] or b[3]<=c[1] or c[3]<=b[1], f'overlap: {plain(o.text)!r} / {plain(q.text)!r}'
        boxes.append((o,b))
    for o in L.globals().all.values():
        if o.kind=='Button' and visible(o) and 'UIPanelButton' in (o.tmpl or ''):
            c=solve(o,C)
            for q,b in boxes:
                if q.parent is not o and q.parent.parent is not o and q.parent is o.parent:
                    assert b[2]<=c[0] or c[2]<=b[0] or b[3]<=c[1]+1 or c[3]<=b[1]+1, f'button over text: {plain(q.text)!r} {b} {c}'
def render(L,roots,path,bg=(58,64,54)):
    """draws the windows with the game's own textures (read by atlas.py)"""
    import atlas as T
    from PIL import ImageChops, ImageOps
    C={}; S=2; G=L.globals(); rs=[G[r] for r in roots if G[r].shown]
    R=[solve(r,C) for r in rs]; ox,oy=min(r[0] for r in R)-24,min(r[1] for r in R)-24
    im=Image.new('RGBA',(int((max(r[2] for r in R)-ox+24)*S),int((max(r[3] for r in R)-oy+44)*S)),bg+(255,))
    def put(t,x0,y0,x1,y1,tint=None,al=1,desat=False):
        w,h=round((x1-x0)*S),round((y1-y0)*S)
        if w<1 or h<1: return
        t=t.convert('RGBA').resize((w,h),Image.LANCZOS)
        if desat: a=t.getchannel('A'); t=ImageOps.grayscale(t).convert('RGBA'); t.putalpha(a)
        if tint or al!=1:
            c=list(tint or (1,1,1)); t=ImageChops.multiply(t,Image.new('RGBA',t.size,tuple(int(min(1,v)*255) for v in c[:3])+(int(255*al*(c[3] if len(c)>3 else 1)),)))
        x,y=round((x0-ox)*S),round((y0-oy)*S); lay=Image.new('RGBA',im.size,(0,0,0,0)); lay.paste(t,(x,y)); im.alpha_composite(lay)
    def tile(t,x0,y0,x1,y1,tint=None,al=1,size=None):
        w,h=int(x1-x0),int(y1-y0); u=t.resize((size,size)) if size else t; o=Image.new('RGBA',(w,h))
        for i in range(0,w,u.width):
            for j in range(0,h,u.height): o.paste(u,(i,j))
        put(o,x0,y0,x1,y1,tint,al)
    def nine(r,p,k):          # corners and edges of a NineSlice layout: names and offsets
        d={}
        for q,(n,dx,dy) in p.items(): t=T.atlas(n); d[q]=(t,t.width*k,t.height*k,dx,dy)
        x0,y0,x1,y1=r; t,w,h,dx,dy=d['tl']; a=(x0+dx,y0-dy); put(t,a[0],a[1],a[0]+w,a[1]+h); tl=(a[0],a[1],w,h)
        t,w,h,dx,dy=d['tr']; b=(x1+dx-w,y0-dy); put(t,*b,b[0]+w,b[1]+h); tr=(*b,w,h)
        t,w,h,dx,dy=d['bl']; c=(x0+dx,y1-dy-h); put(t,*c,c[0]+w,c[1]+h); bl=(*c,w,h)
        t,w,h,dx,dy=d['br']; e=(x1+dx-w,y1-dy-h); put(t,*e,e[0]+w,e[1]+h)
        put(d['t'][0],tl[0]+tl[2],tl[1],tr[0],tl[1]+d['t'][2]); put(d['b'][0],bl[0]+bl[2],bl[1],e[0],bl[1]+d['b'][2])
        put(d['l'][0],tl[0],tl[1]+tl[3],tl[0]+d['l'][1],bl[1]); put(d['r'][0],x1+d['tr'][3]-d['r'][1],tr[1]+tr[3],x1+d['tr'][3],e[1])
    def border(r,f,e,c):      # classic edge file: left right top bottom topleft topright bottomleft bottomright
        t=T.file(f); n=t.height; P=[t.crop((i*n,0,i*n+n,n)) for i in range(8)]; x0,y0,x1,y1=r; al=c[3]; c=c[:3]
        if al<=0: return
        put(P[0],x0,y0+e,x0+e,y1-e,c,al); put(P[1],x1-e,y0+e,x1,y1-e,c,al); put(P[2].rotate(-90),x0+e,y0,x1-e,y0+e,c,al); put(P[3].rotate(-90),x0+e,y1-e,x1-e,y1,c,al)
        put(P[4],x0,y0,x0+e,y0+e,c,al); put(P[5],x1-e,y0,x1,y0+e,c,al); put(P[6],x0,y1-e,x0+e,y1,c,al); put(P[7],x1-e,y1-e,x1,y1,c,al)
    def words(o):
        x0,y0,x1,y1=[(v-(ox if i%2==0 else oy))*S for i,v in enumerate(solve(o,C))]; w=tw(o)*S
        x=x1-w if o.just=='RIGHT' else (x0+x1-w)/2 if o.just=='CENTER' else x0
        col=tuple(int(c*255) for c in list(o.color.values())[:3]); cur=col; f=ImageFont.truetype(FRIZ,round(o.font*S)); d=ImageDraw.Draw(im)
        for part in re.split(r'(\|c[0-9a-f]{8}|\|r)',o.text or ''):
            if part.startswith('|c'): cur=tuple(int(part[i:i+2],16) for i in(4,6,8)); continue
            if part=='|r': cur=col; continue
            for k,c in ((S,(0,0,0)),(0,cur)): d.text((x+k,(y0+y1)/2+k),part,font=f,fill=c,anchor='lm')
            x+=f.getlength(part)
    M_={'tl':('UI-Frame-PortraitMetal-CornerTopLeft',-13,16),'tr':('UI-Frame-Metal-CornerTopRight',2,16),'bl':('UI-Frame-Metal-CornerBottomLeft',-13,-8),'br':('UI-Frame-Metal-CornerBottomRight',2,-8),'t':('_UI-Frame-Metal-EdgeTop',0,0),'b':('_UI-Frame-Metal-EdgeBottom',0,0),'l':('!UI-Frame-Metal-EdgeLeft',0,0),'r':('!UI-Frame-Metal-EdgeRight',0,0)}
    I_={'tl':('UI-Frame-InnerTopLeft',0,0),'tr':('UI-Frame-InnerTopRight',0,0),'bl':('UI-Frame-InnerBotLeftCorner',0,-1),'br':('UI-Frame-InnerBotRight',0,-1),'t':('_UI-Frame-InnerTopTile',0,0),'b':('_UI-Frame-InnerBotTile',0,0),'l':('!UI-Frame-InnerLeftTile',0,0),'r':('!UI-Frame-InnerRightTile',0,0)}
    def walk(o):
        if not o.shown: return
        r=solve(o,C); m=o.tmpl or ''; late=[]
        if r and 'PortraitFrame' in m: tile(T.file('Interface\\FrameGeneral\\UI-Background-Rock'),r[0]+2,r[1]+21,r[2]-2,r[3]-2)
        if r and 'InsetFrame' in m: tile(T.file('Interface\\FrameGeneral\\UI-Background-Marble'),*r); nine(r,I_,1)
        if r and o.bd:
            e=o.bd.insets.left; b=(r[0]+e,r[1]+e,r[2]-e,r[3]-e); c=list(o.bdc.values())
            if 'WHITE' in o.bd.bgFile: put(Image.new('RGBA',(4,4),(255,)*4),*b,c[:3],c[3])
            else: tile(T.file(o.bd.bgFile),*b,c[:3],c[3],o.bd.tileSize)
            border(r,o.bd.edgeFile,o.bd.edgeSize,list(o.bde.values()))
        if r and 'UIPanelButton' in m:
            t=T.file('Interface\\Buttons\\UI-Panel-Button-Up'); q=t.crop((0,0,80,22)); w=r[2]-r[0]
            put(q.crop((0,0,12,22)),r[0],r[1],r[0]+12,r[3]); put(q.crop((12,0,68,22)),r[0]+12,r[1],r[2]-12,r[3]); put(q.crop((68,0,80,22)),r[2]-12,r[1],r[2],r[3])
        if r and o.lock: put(T.file('Interface\\Buttons\\UI-Panel-Button-Highlight').crop((0,0,80,22)).point(lambda v:v),*r,None,.55)
        if r and 'PanelTab' in m:
            k='activetab' if o.sel else 'tab'; a,b,c=T.atlas(f'uiframe-{k}-left'),T.atlas(f'_uiframe-{k}-center'),T.atlas(f'uiframe-{k}-right'); h=a.height
            put(a,r[0]-2,r[1],r[0]+33,r[1]+h); put(c,r[2]-30,r[1],r[2]+7,r[1]+h); put(b,r[0]+33,r[1],r[2]-30,r[1]+h)
        if r and 'UICheckButton' in m:
            put(T.file('Interface\\Buttons\\UI-CheckBox-Up'),*r)
            if o.checked: put(T.file('Interface\\Buttons\\UI-CheckBox-Check'),*r)
        if r and o.kind=='StatusBar' and (o.value or 0)>0: put(T.file(o.sbtex),r[0],r[1],r[0]+(r[2]-r[0])*o.value,r[3],list(o.sbcol.values()))
        kids=list(o.kids.values()); order={'BACKGROUND':0,'BORDER':1,'ARTWORK':2,'OVERLAY':3}
        for k in sorted([k for k in kids if k.kind=='tex' and k.shown],key=lambda k:(order[k.layer],k.lv)):
            q=solve(k,C)
            if not q or not(k.atlas or k.tex): continue
            if k.atlas: t=T.atlas(k.atlas)
            elif not isinstance(k.tex,str): t=T.blp(str(k.tex))
            elif 'AddOns' in k.tex: t=Image.open(f'{A}/Media/EasyPvPIcon.tga')
            else: t=T.file(k.tex)
            if k.tc and not k.atlas: a,b,c,d=k.tc.values(); t=t.crop((round(a*t.width),round(c*t.height),round(b*t.width),round(d*t.height)))
            put(t,*q,list(k.color.values()) if k.color else None,k.alpha or 1,k.desat)
        for k in kids:
            if k.kind not in('tex','text') and k is not o.PortraitContainer and not ('PortraitFrame' in m and (k.lvl or 0)>500): walk(k)
        if 'PortraitFrame' in m:
            walk(o.PortraitContainer); nine(r,M_,.5); put(T.atlas('RedButton-Exit'),r[2]-28,r[1]-3,r[2],r[1]+25)
            for k in kids:          # what stands above the title bar, whose border is at level 500
                if k.kind not in('tex','text') and (k.lvl or 0)>500: walk(k)
        for k in kids:
            if k.isText and k.shown and k.text: words(k)
    for r in rs: walk(r)
    im.convert('RGB').save(path)
def get(L,fn):
    if fn=='text': return text(L)
    t=L.eval(fn+'()'); return t[0] if isinstance(t,tuple) else t
def has(L,s,fn='text'):
    t=get(L,fn); assert s in t, f'missing {s!r} in:\n{t}'
def hasnt(L,s,fn='text'):
    t=get(L,fn); assert s not in t, f'unexpected {s!r} in:\n{t}'
AB='world={inside=true,id=529} pois={[1609]=36,[1615]=28,[1621]=25,[1624]=16,[1631]=35} fire("PLAYER_ENTERING_WORLD",false,false) tick(1)'
def t_world():
    L=boot(); assert L.eval('EasyPvPStatus.shown') is False and L.eval('EasyPvPPanel.shown') is False
    L.execute('EasyPvPMinimapButton.s.OnClick(nil,"LeftButton")'); assert L.eval('EasyPvPPanel.shown') and not L.eval('EasyPvPStatus.shown')
    has(L,'Scout  Rank 1'); has(L,'Next: Grunt, Rank 2'); has(L,'300 / 900 Rank Points'); has(L,'1,650'); has(L,'to go, rank 3'); has(L,'Honor  1,000 / 25,000'); check_layout(L)
    L.execute('prog.renownReputationEarned=400 reps[889].currentStanding=12250 fire("UPDATE_FACTION") tick(2)'); has(L,'400 / 900 Rank Points'); has(L,'This session: +100 RP, +0 Honor')
    L.execute('NS.TogglePanel("Reputation")'); has(L,'Warsong Gulch'); has(L,'3,250 / 12,000'); has(L,'+250 this session   Honored'); has(L,'Arathi Basin | Exalted'); has(L,'Not met yet'); hasnt(L,'/ 900'); check_layout(L)
    L.execute('NS.TogglePanel("Rank") prog.renownLevel=3 prog.renownReputationEarned=0 prog.renownLevelThreshold=1200 tick(2)'); has(L,'Reached')
    L.execute('prog.renownLevel=0 prog.renownReputationEarned=5 prog.renownLevelThreshold=750 tick(2)'); has(L,'Civilian'); has(L,'5 / 750')
    L.execute('prog.renownLevel=14 prog.renownLevelThreshold=0 tick(2)'); has(L,'High Warlord  Rank 14'); has(L,'Highest rank reached'); check_layout(L)
    L.execute('prog=nil tick(2)'); has(L,'Rank not available yet'); check_layout(L)
    L.execute('NS.TogglePanel("Rank")'); assert not L.eval('EasyPvPPanel.shown')
def t_ab():
    L=boot(); L.execute(AB); assert L.eval('askedMap')==1461
    has(L,'Blacksmith'); has(L,'held | 1 | 2'); check_layout(L)
    L.execute('pois[1609]=nil pois[1612]=37 tick(1)'); has(L,'Stables | 1:0'); has(L,'Stables assaulted by Alliance - captured in 1:01','said'); check_layout(L)
    L.execute('tick(30)'); has(L,'Stables | 0:3')
    L.execute('tick(29)'); has(L,'Stables | 0:0')
    L.execute('tick(3)'); has(L,'Stables | now')
    L.execute('pois[1612]=nil pois[1610]=38 tick(1)'); hasnt(L,'Stables |'); has(L,'held | 2 | 2'); has(L,'Stables captured by Alliance','said')
    L.execute('pois[1610]=nil pois[1613]=39 tick(1) pois[1613]=nil pois[1610]=38 tick(1)'); has(L,'Stables defended by Alliance','said')
    L.execute('pois[1610]=nil pois[1613]=39 tick(20) pois[1613]=nil pois[1612]=37 tick(1)'); has(L,'Stables | 1:0')
    L.execute('fire("PVP_MATCH_COMPLETE") tick(1)'); hasnt(L,'1:0')
BTN='(function() local t={} for _,f in ipairs(all) do if f.attr.type=="macro" and f.parent~=UIParent then local v,p=f.shown,f.parent while p do v=v and p.shown p=p.parent end if v then t[#t+1]=f end end end return t end)()'
def t_calls():
    L=boot(); L.execute(AB); b=list(L.eval(BTN).values()); assert len(b)==5*4+4,len(b)
    m=[x.attr.macrotext for x in b]; assert m[0]=='/i EasyPvP: Incoming at Stables!' and '/i EasyPvP: Farm is safe.' in m and all(x.startswith('/i EasyPvP: ') and len(x)<=255 for x in m),m
    # a whole match in combat: the stub errors on anything the game would block
    L.execute('combat=true pois[1609]=nil pois[1612]=37 tick(20) pois[1612]=nil pois[1610]=38 pois[1615]=nil pois[1618]=29 tick(3)'); has(L,'Blacksmith | 0:5')
    L.execute('SlashCmdList.EASYPVP("config") NS.db.calls=false NS.ApplyVisibility() tick(1)'); assert len(list(L.eval(BTN).values()))==24
    L.execute('combat=false tick(1)'); assert len(list(L.eval(BTN).values()))==0; check_layout(L)
    L.execute('NS.db.calls=true tick(1) combat=true world={inside=false} fire("PLAYER_ENTERING_WORLD",false,false) tick(2)'); assert L.eval('EasyPvPStatus.shown') and not L.eval('EasyPvPInfo.shown')
    L.execute('combat=false tick(1)'); assert not L.eval('EasyPvPStatus.shown')
    # reload during combat: timers still show, the buttons follow after the fight
    L=boot('combat=true EasyPvPDB={match={id=529,t=1000095,points={[1]={state="contested",owner="Alliance",since=1000080}}}}','world={inside=true,id=529} pois={[1612]=37}')
    L.execute('tick(1)'); has(L,'Stables | 0:40'); assert not L.eval('EasyPvPStatus.shown'); L.execute('combat=false tick(1)'); assert L.eval('EasyPvPStatus.shown')
    # dragging when combat starts
    L.execute('EasyPvPStatus.s.OnDragStart(EasyPvPStatus) fire("PLAYER_REGEN_DISABLED") combat=true EasyPvPStatus.s.OnDragStop(EasyPvPStatus) EasyPvPStatus.s.OnDragStart(EasyPvPStatus)'); assert L.eval('NS.db.framePos[1]') and not L.eval('EasyPvPStatus.moving')
def t_warn():
    n=lambda: L.eval('#sent'); last=lambda: L.eval('sent[#sent]')
    shift=lambda: [x.attr['shift-macrotext1'] for x in L.eval(BTN).values() if x.attr['shift-macrotext1']]
    take=' pois[1609]=nil pois[1612]=37 '; back=' pois[1612]=nil pois[1610]=38 '
    # not the leader, then the leader: only changes, by itself, in combat too
    L=boot(); L.execute('locked=false '+AB+take+'tick(9)'); assert n()==0 and not shift()
    L.execute('leader=true tick(9)'); assert n()==0 and '/rw EasyPvP: Incoming at Farm!' in shift(); hasnt(L,'Raid warning'); check_layout(L)
    L.execute('combat=true'+back+'tick(1)'); assert last()=='RAID_WARNING EasyPvP: Stables captured by Alliance',last()
    L.execute('pois[1610]=nil pois[1613]=39 tick(6)'); assert n()==2 and re.fullmatch('RAID_WARNING EasyPvP: Stables assaulted by Horde - captured in (1:01|1:00|0:59|0:58)',last()),last()
    L.execute('pois[1613]=nil pois[1610]=38 pois[1615]=nil pois[1618]=29 tick(6)'); assert n()==3 and last().startswith('RAID_WARNING EasyPvP: Stables defended by Alliance. Blacksmith assaulted by Horde - captured in '),last()
    # two changes close together: the second waits, and nothing is said twice
    L.execute('pois[1631]=nil pois[1632]=32 tick(0.5) pois[1610]=nil pois[1613]=39 tick(1)'); assert n()==4; L.execute('tick(9)'); assert n()==5 and 'Farm' not in last() and 'Stables' in last(),last()
    # turned off, on again without a flood, match over
    L.execute('NS.db.warn=false pois[1613]=nil pois[1610]=38 tick(9) NS.db.warn=true tick(9)'); assert n()==5
    L.execute('fire("PVP_MATCH_COMPLETE",0) pois[1610]=nil pois[1613]=39 tick(9)'); assert n()==5; hasnt(L,'does not let','said')
    # chat locked but the game sends it anyway: keeps going
    L=boot(); L.execute('leader=true '+AB+take+'tick(5)'+back+'tick(5)'); assert n()==2
    # refused: one try, one message, and no more tries on this version of the game, not even next match
    L=boot(); L.execute('tries=0 refuse=true leader=true local f=C_ChatInfo.SendChatMessage C_ChatInfo.SendChatMessage=function(...) tries=tries+1 f(...) end '+AB+take+'tick(5)'+back+'tick(5)'); assert n()==0 and L.eval('tries')==1 and get(L,'said').count('does not let addons send raid warnings')==1
    L.execute('world={inside=false} fire("PLAYER_ENTERING_WORLD",false,false) tick(2) '+AB+take+'tick(5)'); assert L.eval('tries')==1
    L.execute('locked=false refuse=false'+back+'tick(5)'); assert n()==1                                    # unlocked: speaks again
    L.execute('locked=true build="99" pois[1610]=nil pois[1613]=39 tick(5)'); assert n()==2                     # a new version of the game: tried again
    L.execute('locked=SECRET UnitIsGroupLeader=function() return SECRET end pois[1613]=nil pois[1610]=38 tick(5)'); assert n()==2
    L.execute('UnitIsGroupLeader=function() return true end C_ChatInfo=nil pois[1610]=nil pois[1613]=39 tick(5)')
    # flags, and a crowd of points at once
    L=boot(); L.execute('leader=true wid[1891]={state=1,text="0/3"} wid[1892]={state=1,text="0/3"} world={inside=true,id=489} fire("PLAYER_ENTERING_WORLD",false,false) tick(5)'); assert n()==0
    L.execute('wid[1892].state=2 tick(5)'); assert last()=='RAID_WARNING EasyPvP: Horde has the Alliance flag'; L.execute('wid[1892].state=1 tick(5)'); assert last()=='RAID_WARNING EasyPvP: Horde no longer has the Alliance flag' and n()==2
    L=boot(); L.execute('leader=true di(false,false,0,0) world={inside=true,id=2997} pois={[8768]=33} fire("PLAYER_ENTERING_WORLD",false,false) tick(5) di(true,false,0,0) tick(5)'); assert last()=='RAID_WARNING EasyPvP: Alliance has the flag',last()
    L=boot(); L.execute('leader=true world={inside=true,id=30} for _,p in ipairs(NS.BGS[30].points) do pois[p[3]]=p[2]=="tower" and 11 or p[2]=="mine" and 3 or 15 end fire("PLAYER_ENTERING_WORLD",false,false) tick(4) for _,p in ipairs(NS.BGS[30].points) do pois[p[3]]=p[2]=="tower" and 12 or p[2]=="mine" and 3 or 14 end tick(9)'); assert n()==1 and 150<len(last())<=255+13,last()
    # nothing goes out in test mode
    L=boot(); L.execute('leader=true SlashCmdList.EASYPVP("test") tick(9)'); assert n()==0
def t_share():
    btn=lambda L: [o for o in L.globals().all.values() if o.lab and o.lab.text=='Share in battleground chat']
    def state(L): p,b=[next((o for o in btn(L) if bool(o.protected)==k),None) for k in (False,True)]; return p,b,visible(p),b is not None and visible(b)
    L=boot(); L.execute('SlashCmdList.EASYPVP("config") tick(1)'); p,b,pv,bv=state(L); assert pv and not bv; check_layout(L); p.s.OnClick(p); has(L,'you can share EasyPvP while you are in a battleground','said')
    assert not L.globals().EasyPvPPanel.protected                                                # the window itself stays free in combat
    L.execute(AB); p,b,pv,bv=state(L); assert bv and not pv; assert solve(b,{})==solve(p,{}); check_layout(L)
    m=b.attr.macrotext; assert m.startswith('/i EasyPvP: ') and 'CurseForge' in m and len(m)<=255,len(m)
    L.execute('EasyPvPPanel:ClearAllPoints() EasyPvPPanel:SetPoint("CENTER",50,-30) tick(1)'); assert solve(b,{})==solve(p,{})      # follows the window
    # combat: out of the way, and the window opens, closes and changes pages as always
    L.execute('fire("PLAYER_REGEN_DISABLED") combat=true tick(1)'); p,b,pv,bv=state(L); assert pv and not bv; p.s.OnClick(p); has(L,'when combat ends','said')
    L.execute('NS.TogglePanel() tick(1) NS.TogglePanel("Settings") tick(1) NS.TogglePanel("Weekly") tick(1) NS.TogglePanel("Settings") tick(1) combat=false tick(1)'); assert state(L)[3]
    # clicked: once a minute
    b.s.PostClick(b); L.execute('tick(1)'); assert state(L)[2] and not state(L)[3]; p.s.OnClick(p); has(L,'just shared','said'); L.execute('tick(60)'); assert state(L)[3]
    # gone with the page, the window and the battleground
    L.execute('NS.TogglePanel("Weekly") tick(1)'); assert not state(L)[3]; L.execute('NS.TogglePanel("Settings") tick(1)'); assert state(L)[3]; L.execute('NS.TogglePanel()'); assert not state(L)[3]
    L.execute('NS.TogglePanel("Settings") tick(1) world={inside=false} fire("PLAYER_ENTERING_WORLD",false,false) tick(1)'); assert not state(L)[3]
    L.execute('NS.ToggleTest() tick(1)'); assert not state(L)[3]
def t_gear():
    L=boot(); L.execute(AB+' combat=true EasyPvPStatusSettings.s.OnEnter(EasyPvPStatusSettings) EasyPvPStatusSettings.s.OnClick(EasyPvPStatusSettings) tick(1)'); assert L.eval('EasyPvPPanel.shown'); has(L,'announce objectives as raid warnings'); check_layout(L)
    L.execute('EasyPvPStatusSettings.s.OnClick(EasyPvPStatusSettings)'); assert not L.eval('EasyPvPPanel.shown')
    C={}; g=solve(L.globals().EasyPvPStatusSettings,C); s=solve(L.globals().EasyPvPStatus,C); assert s[0]<g[0] and g[2]<s[2] and s[1]<g[1] and g[3]<s[1]+36
    for o,r in texts(L)[0]:
        if o.parent.n==L.globals().EasyPvPStatus.n: assert r[2]<=g[0] or r[1]>=g[3],o.text
def t_requeue():
    L=boot(); L.execute(AB+' pois[1609]=nil pois[1612]=37 tick(5) fire("PLAYER_ENTERING_WORLD",false,false) tick(1)')
    has(L,'Stables | ...')   # seen mid-assault: no invented time
def t_reload():
    db='EasyPvPDB={match={id=529,t=1000095,points={[1]={state="contested",owner="Alliance",since=1000080}}}}'
    L=boot(db,'world={inside=true,id=529} pois={[1612]=37}'); L.execute('tick(1)'); has(L,'Stables | 0:40')
def t_dsi():
    L=boot(); L.execute('world={inside=true,id=2997} pois={[8768]=31,[8771]=217,[8772]=150,[8773]=145,[8774]=45} fire("PLAYER_ENTERING_WORLD",false,false) tick(1)')
    assert L.eval('askedMap')==2524; has(L,'Flag | at its stand'); has(L,'Camp'); check_layout(L)
    L.execute('pois[8774]=nil pois[8768]=34 di(false,true,100,100) tick(1)'); has(L,'Darkspear Islands | 100 | 100'); has(L,'Camp | 1:00'); has(L,'Flag | carried by Horde')
    L.execute('pois[8771]=218 pois[8772]=154 pois[8773]=147 tick(1)'); has(L,'Shipwreck Cove | 1:00'); check_layout(L)
    L.execute('tick(9) pois[8768]=35 tick(1)'); hasnt(L,'Camp |')
    L.execute('di(false,false,150,188) tick(2)'); has(L,'Flag back | in ~0:23'); hasnt(L,'carried by')   # +88: captured
    L.execute('di(true,false,150,188) tick(1)'); hasnt(L,'Flag back'); has(L,'Flag | carried by Alliance')
    L.execute('di(false,false,200,188) tick(2)'); has(L,'Flag back | in ~0:11')                         # +50 is a base tick: dropped
    L.execute('tick(14)'); hasnt(L,'Flag back')
def t_av():
    L=boot(); L.execute('world={inside=true,id=30} pois={[1250]=11,[1349]=13,[1099]=3} fire("PLAYER_ENTERING_WORLD",false,false) tick(1)'); has(L,'Nothing is being captured'); has(L,'held | 2 | 1'); check_layout(L)
    assert len(list(L.eval(BTN).values()))==4
    L.execute('pois[1250]=nil pois[1354]=12 tick(1)'); has(L,'Dun Baldar North Bunker | Horde in 5:01'); hasnt(L,'Iceblood'); check_layout(L)
    L.execute('NS.db.onlyActive=false tick(1)'); has(L,'Iceblood Graveyard | Horde'); check_layout(L); L.execute('NS.db.onlyActive=true')
    L.execute('tick(240) pois[1354]=nil pois[1352]=55 tick(1)'); has(L,'destroyed','said')
def t_wsg():
    L=boot(); L.execute('wid[1891]={state=1,text="0/3"} wid[1892]={state=1,text="0/3"} world={inside=true,id=489} fire("PLAYER_ENTERING_WORLD",false,false) tick(1)'); has(L,'Alliance flag | safe'); has(L,'Warsong Gulch | 0 | 0'); check_layout(L)
    assert len(list(L.eval(BTN).values()))==8
    L.execute('wid[1892]={state=2,text="0/3"} tick(1)'); has(L,'Alliance flag | carried by Horde'); has(L,'Horde flag | safe')
    L.execute('wid[1892]={state=1,text="1/3"} tick(2)'); has(L,'Flag back | in ~0:1'); hasnt(L,'carried'); has(L,'Warsong Gulch | 0 | 1')
    L.execute('wid[1892]={state=1,text=SECRET} tick(20)'); has(L,'Alliance flag | safe')
    L.execute('world={inside=false} fire("PLAYER_ENTERING_WORLD",false,false) tick(2)'); assert not L.eval('EasyPvPStatus.shown')
def t_secret():
    L=boot(); L.execute('secretmode=true honor=SECRET hks=SECRET '+AB); has(L,'Waiting for the battleground map')
    L.execute('NS.TogglePanel() prog.renownLevel=SECRET reps[889].currentStanding=SECRET tick(6)'); has(L,'Rank not available yet'); hasnt(L,'Honor  ')
    L.execute('fire("PVP_MATCH_COMPLETE",SECRET) world={inside=false} fire("PLAYER_ENTERING_WORLD",false,false) tick(30) NS.TogglePanel("History") tick(1)'); has(L,'Arathi Basin')
def t_cmds():
    L=boot(); L.execute('for _,c in ipairs{"","","test","status","test","config","options","help","history","minimap","minimap"} do SlashCmdList.EASYPVP(c) tick(1) end')
    L.execute('SlashCmdList.EASYPVP("test") tick(1)'); has(L,'Arathi Basin  (test) | 900 | 760'); has(L,'to win'); has(L,'Lumber Mill | 0:3')
    b=list(L.eval(BTN).values()); assert all(x.attr.macrotext is None for x in b)                 # nothing is said outside battlegrounds
    L.globals().B=b[0]; L.execute('B.s.PostClick(B) B.s.OnEnter(B) B.s.OnLeave(B) tick(1)'); has(L,'this says: EasyPvP: Incoming at Stables!','said')
    L.execute('NS.db.repsInBG=true tick(1)'); has(L,'Scout | 300 / 900'); check_layout(L); L.execute('NS.db.calls=false tick(1)'); check_layout(L); L.execute('NS.db.calls=true')
    L.execute('SlashCmdList.EASYPVP("test") tick(2)'); assert not L.eval('EasyPvPStatus.shown')
    L.execute('EasyPvPPanel:Hide() EasyPvPMinimapButton.s.OnClick(nil,"RightButton") EasyPvPMinimapButton.s.OnEnter(EasyPvPMinimapButton)'); has(L,'Battleground box'); check_layout(L)
    before=L.eval('NS.db.predict'); L.execute('for _,f in ipairs(frames) do if f.kind=="CheckButton" then f.s.OnClick(f) end end'); assert L.eval('NS.db.predict')!=before
def play(winner, gain, id=489, rep=0, hon=0, k=0, secs=1): return f'world={{inside=true,id={id}}} fire("PLAYER_ENTERING_WORLD",false,false) tick({secs}) fire("PVP_MATCH_COMPLETE",{winner}) prog.renownReputationEarned=prog.renownReputationEarned+{gain} reps[889].currentStanding=reps[889].currentStanding+{rep} honor=honor+{hon} hks=hks+{k} world={{inside=false}} fire("PLAYER_ENTERING_WORLD",false,false) tick(22) '
def tip(L,o='NS.Pages.Rank.tiles[2]'):
    L.execute(f'TIP={{}} local keep=GameTooltip.AddLine GameTooltip.AddLine=function(_,t) TIP[#TIP+1]=t end {o}.s.OnEnter({o}) {o}.s.OnLeave({o}) GameTooltip.AddLine=keep'); return list(L.eval('TIP').values())
def t_steps():
    step=lambda k: L.execute(f'local b=NS.Pages.Rank.steps.{k} b.s.OnEnter(b) b.s.OnClick(b) b.s.OnLeave(b) tick(1)')
    shown=lambda: [k for k,v in L.eval('NS.Pages').items() if v.shown]
    sel=lambda: [i for i in range(1,8) if L.globals()[f'EasyPvPPanelTab{i}'].sel]
    L=boot(None,'prog.weekNumber=3 qdone={true,true} qlog[3]={8,25}'); L.execute('NS.TogglePanel("Rank") tick(1)'); check_layout(L)
    has(L,'What to do next'); has(L,'Weekly quest | Week 3: '); has(L,', 8 / 25 | >'); has(L,"Battleground to run | "); has(L,"bonus Rank Points this week"); has(L,'Next purchase | ')
    step('weekly'); assert shown()==['Weekly'] and sel()==[2]; L.execute('NS.TogglePanel("Rank")')
    step('run'); assert shown()==['Road to 14'] and sel()==[3]; L.execute('NS.TogglePanel("Rewards") NS.Rewards.View("weapons") NS.TogglePanel("Rank")')
    step('buy'); assert shown()==['Rewards'] and sel()==[4] and L.eval('NS.Rewards.View()')=='next'; has(L,'Next goal'); hasnt(L,'Brave Stonehide'); check_layout(L)
    assert tip(L,'NS.Pages.Rank.steps.buy')==['Open Rewards']
    # the slash command opens that view, closes it when it is there, and keeps whichever view was open
    L.execute('SlashCmdList.EASYPVP("journey")'); assert not L.eval('EasyPvPPanel.shown'); L.execute('SlashCmdList.EASYPVP("upgrade")'); assert L.eval('EasyPvPPanel.shown')
    L.execute('NS.Rewards.View("blue") tick(1)'); hasnt(L,'Next goal'); L.execute('SlashCmdList.EASYPVP("upgrade") tick(1)'); assert L.eval('EasyPvPPanel.shown'); has(L,'Next goal')
    L.execute('NS.Rewards.View("blue") NS.TogglePanel("Rank") EasyPvPPanelTab4.s.OnClick()'); has(L,'Blue armor for Arms, Fury')
    # the cog: to Settings and back to where you were; no tab is lit meanwhile
    cog='EasyPvPPanelSettings.s.OnEnter(EasyPvPPanelSettings) EasyPvPPanelSettings.s.OnClick(EasyPvPPanelSettings) EasyPvPPanelSettings.s.OnLeave(EasyPvPPanelSettings) '
    L.execute(cog); assert shown()==['Settings'] and sel()==[] and L.eval('EasyPvPPanelSettings.lock'); check_layout(L)
    L.execute(cog); assert shown()==['Rewards'] and sel()==[4] and not L.eval('EasyPvPPanelSettings.lock')
    L.execute('NS.TogglePanel("Settings") NS.TogglePanel() NS.TogglePanel()'); assert shown()==['Rank']                        # opened again it starts on Overview
    L.execute('NS.TogglePanel() NS.TogglePanel("Settings") '+cog); assert shown()==['Rank']
    # every weekly state, at the cap, low level, no data
    L.execute('qlog[3]={25,25} tick(1)'); has(L,'hand it in'); L.execute('qlog={} tick(1)'); has(L,'pick it up'); check_layout(L)
    L.execute('qdone={true,true,true,true,true,true,true,true} prog.weekNumber=8 qlog[9]={120,200} tick(1)'); has(L,'Week 9: Kill 200 players in Alterac Valley, 120 / 200'); check_layout(L)
    L.execute('for i=1,3 do table.insert(NS.History(),{bg="Alterac Valley",t=1000000,len=600,res="win",honor=900}) table.insert(NS.History(),{bg="Warsong Gulch",t=1000000,len=600,res="win",honor=90}) end tick(1)'); has(L,'Battleground to run | Warsong Gulch, your fastest Rank Points'); check_layout(L)
    L.execute('prog.renownLevel=3 prog.renownReputationEarned=0 prog.currentWeekProgressiveMaxLevel=3 tick(1)'); has(L,'Alterac Valley, your fastest Honor'); check_layout(L)
    L.execute('level=40 tick(1)'); has(L,'From level 60'); L.execute('level=60 class="MONK" tick(1)'); has(L,'No PvP set for your class'); check_layout(L)
    L.execute('side=nil prog=nil UnitLevel=function() return SECRET end C_DateAndTime.GetSecondsUntilWeeklyReset=function() return SECRET end for i=#NS.History(),1,-1 do table.remove(NS.History(),i) end tick(1)'); has(L,'Any of them'); check_layout(L); tip(L)
def t_matches():
    DONE='for i=1,10 do qdone[i]=true end '
    L=boot(None,DONE); L.execute('NS.TogglePanel() tick(1)')          # 300/900: 600 to go, half wins at 100/25 = 62.5 a match
    has(L,'600'); has(L,'~10'); has(L,'if you win half'); hasnt(L,'after weeklies')
    assert tip(L)==['Battlegrounds to the next rank','If you win every one: 6','If you lose every one: 24','A win pays 100 Rank Points, a loss 25','In the bonus battleground 150 and 35'],tip(L)
    L.execute(play(1,35)); has(L,'0 - 1'); has(L,'565'); assert tip(L)[1:3]==['If you win every one: 6','If you lose every one: 23']   # a bonus match doesn't change what the others pay
    L.execute(play(0,0,id=30)*3); has(L,'0 - 1')                                                # Alterac Valley stays out of it
    L.execute(play(0,150)+play(1,35)+play(1,35)+play(1,35)); has(L,'at 20% wins'); has(L,'310'); has(L,'~8')      # 310/40
    L.execute(play(255,0)); has(L,'1 - 4')                                                      # draw
    L.execute('prog.currentWeekProgressiveMaxLevel=1 tick(2)'); has(L,"above this week's cap"); check_layout(L)
    L.execute('prog.renownLevel=14 prog.renownLevelThreshold=0 tick(2)'); assert len(tip(L))==3
    # the same answer on Overview and Road to 14, whatever was paid last, with and without weeklies
    for level in (60,40):
        for w,l in ((9,11),(7,3),(1,1)):
            for q in (0,1,2,3,10):
                for have in (0,420,880):
                    L=boot(None,f'level={level} for i=1,{q} do qdone[i]=true end prog.renownLevel=4 prog.renownLevelThreshold=1350 prog.renownReputationEarned={have}')
                    L.execute(f'NS.db.records["Me-Realm"]={{w={w},l={l}}} NS.db.rates={{win=150,loss=35}} NS.TogglePanel("Rank") tick(1)'); check_layout(L)
                    e,r=L.eval('NS.MatchesNeeded(NS.ReadRank())'),L.eval('NS.ReadRoad(NS.ReadRank())[5]'); assert (e.matches,e.wins,e.bonus,e.points)==(r.battles,r.wins,r.bonus,r.todo),(level,w,l,q,have,dict(e),dict(r))
                    if level==40: assert e.weeklies==0 and e.matches>0
                    has(L,'weeklies are enough' if e.matches==0 else f'~{e.matches}\n')
    L=boot(None,'prog.weekNumber=0 prog.renownLevel=4 prog.renownLevelThreshold=1350 prog.renownReputationEarned=0'); L.execute('NS.db.records["Me-Realm"]={w=9,l=11} NS.TogglePanel("Rank") tick(1)'); has(L,'at 45%, after weeklies'); assert tip(L)[1:3]==['Counted after 1 weekly, worth 500 Rank Points','If you win every one: 9']; check_layout(L)   # 1,350 less 500
def t_title():
    L=boot()
    for v,want in (('v3.1.1','3.1.1'),('3.10.0','3.10.0'),('v4.0','4.0'),('@project-version@','')): L.execute(f'C_AddOns.GetAddOnMetadata=function() return "{v}" end'); assert L.eval('NS.TitleText()').endswith('|cffffd100'+want+'|r'),v
def t_sets():
    L=boot(None,'prog.renownLevel=9 '); many=[(s,c) for s in ('Horde','Alliance') for c,v in L.eval(f'NS.PVP_SETS.{s}').items() if len(v)>1]; assert many
    press='for _,o in ipairs(all) do if o.lab and o.lab.text:find("^Show ") and o:IsVisible() then o.s.OnClick(o) end end '
    s,c=next(x for x in many if x[0]=='Horde'); cls=f'UnitClass=function() return "{c}","{c}" end '
    L=boot(None,cls); n=L.eval(f'#NS.PVP_SETS.Horde.{c}'); pick=lambda: L.eval(f'NS.Rewards.Chosen({n})')
    assert pick()==1; L.execute('NS.TogglePanel("Rewards","next") tick(1) '+press); assert pick()==2; has(L,f'set 2 of {n}'); check_layout(L)
    L.execute('for _,o in ipairs(all) do if o.lab and o.lab.text=="Blue armor" then o.s.OnClick(o) end end tick(1)'); has(L,f'set 2 of {n}'); check_layout(L)   # the other page agrees
    saved=L.eval('EasyPvPDB.armorSet["Me-Realm"]'); assert saved==2
    L=boot('EasyPvPDB={armorSet={["Me-Realm"]=2}}',cls); assert pick()==2                                                    # after a /reload
    L.execute('NS.TogglePanel("Rewards")')
    for _ in range(n-1): L.execute(press)
    assert pick()==1; L.execute('EasyPvPDB.armorSet["Me-Realm"]="x"'); assert pick()==1; L.execute('EasyPvPDB.armorSet["Me-Realm"]=99'); assert 1<=pick()<=n
def t_specs():
    # every set and item against the stats in the game's own table
    I={r['ID']:r for r in csv.DictReader(open(f'{DB}/ItemSparse.csv',encoding='utf8'))}
    def stats(i): return {int(I[str(i)][f'StatModifier_bonusStat_{k}']) for k in range(10) if int(I[str(i)][f'StatModifier_bonusStat_{k}'] or 0)>0 and float(I[str(i)][f'StatPercentEditor_{k}'] or 0)>0}
    AGI,STR,INT,AP,HEAL,SP=3,4,5,38,41,45
    def fits(kind,s):
        phys=s&{AGI,STR,AP}
        return {'heal':HEAL in s,'spell':SP in s and not phys and HEAL not in s,'caster':not phys and not s&{HEAL,SP},'physical':bool(phys) and SP not in s,'hybrid':STR in s and bool(s&{INT,SP}),'feral':bool(phys),'tank':not s&{INT,SP,HEAL}}.get(kind,True)
    L=boot(); n=0
    for side in ('Alliance','Horde'):
        for c,sets in L.eval(f'NS.PVP_SETS.{side}').items():
            kinds=list(L.eval(f'NS.SET_FOR.{side}.{c}').values()); assert len(kinds)==len(list(sets.values())) and len(set(kinds))==len(kinds),(side,c)
            for k,q in zip(kinds,sets.values()):
                for half in q.values():
                    have=set().union(*(stats(i) for i in half.values())); assert fits(k,have),(side,c,k,have); n+=1
                    if c=='DRUID' and k=='feral': assert HEAL not in have
    listed=dict(L.eval('NS.ITEM_FOR').items()); assert all(fits(k,stats(i)) for i,k in listed.items() if i!=19324),[i for i,k in listed.items() if not fits(k,stats(i))]
    firsts={r[2] for bg in L.eval('NS.REP_REWARDS').values() for v in bg.values() for r in v.values()}|{i for v in L.eval('NS.PVP_WEAPONS').values() for i in v.values()}
    assert set(listed)<=firsts; plain_=[i for i in firsts-set(listed) if stats(i)-{7}]; assert not plain_,plain_       # only gear with nothing but Stamina goes without
    print('   checked the specs of',n,'armor sets and',len(listed),'items against their stats')
    # on the page
    see=lambda c,v,s='Horde',own=True: L.execute(f'side="{s}" class="{c}" level=60 NS.TogglePanel("Rank") NS.TogglePanel("Rewards","{v}") tick(1)')
    def sets(c,s):
        out=[]
        for k in range(len(list(L.eval(f'NS.SET_FOR.{s}.{c}').values()))): L.execute(f'NS.db.armorSet["Me-Realm"]={k+1}'); see(c,'blue',s); out.append(re.search(r'Blue armor for (.*?)(, set|  |\n| \|)',text(L))[1]); check_layout(L); see(c,'next',s); check_layout(L); has(L,'Your order for '+out[-1])
        return out
    assert sets('SHAMAN','Horde')==['Elemental','Enhancement','Restoration']; assert sets('DRUID','Horde')==['Restoration','Feral','Balance'] and sets('DRUID','Alliance')==['Balance','Feral','Restoration']
    assert sets('PRIEST','Horde')==['Shadow','Discipline, Holy'] and sets('PRIEST','Alliance')==['Discipline, Holy','Shadow']; assert sets('PALADIN','Horde')==['Retribution','Holy']; assert sets('WARRIOR','Horde')==['Arms, Fury']; assert sets('MAGE','Horde')==['all specs']
    L.execute('NS.db.armorSet["Me-Realm"]=1'); see('PRIEST','blue'); has(L,'Show Discipline, Holy'); L.execute('NS.db.armorSet["Me-Realm"]=2 tick(1)'); has(L,'Show Shadow'); check_layout(L)
    see('SHAMAN','weapons'); has(L,'For Enhancement'); has(L,'For Elemental, Restoration'); hasnt(L,'For healers'); check_layout(L)
    wheel='for _,o in ipairs(all) do if o.s.OnMouseWheel and o:IsVisible() then o.s.OnMouseWheel(o,%d) end end '
    only='for _,o in ipairs(all) do if o.kind=="CheckButton" and o:IsVisible() then o.s.OnClick(o) end end '
    see('WARRIOR','weapons'); has(L,'For Arms, Fury'); L.execute('for _=1,9 do '+wheel%-4+'end'); has(L,'For Protection'); L.execute(only)
    for c in ('WARRIOR','MAGE','DRUID','HUNTER','MONK'):
        for v in ('weapons','Warsong Gulch','Arathi Basin','Darkspear Islands','Alterac Valley'):
            see(c,v); seen=''
            for _ in range(16): check_layout(L); seen+=text(L); L.execute(wheel%-1)
            if v=='weapons' and c=='WARRIOR': assert 'For healers' in seen and 'For casters' in seen and 'For spell damage' in seen,seen
            if v=='Alterac Valley' and c=='MAGE': assert 'For Arcane' in seen and 'For Frost' in seen
def t_boxcost():
    L=boot(); L.execute('n=0 for _,f in ipairs({"IsQuestFlaggedCompleted","IsOnQuest","ReadyForTurnIn","GetQuestObjectives","GetQuestRewardCurrencies"}) do local o=C_QuestLog[f] C_QuestLog[f]=function(...) n=n+1 return o(...) end end qdone={true,true,true,true} qlog[5]={8,25} '+AB+' tick(4) n=0 tick(10)')
    assert 0<L.eval('n')<=6*50,L.eval('n'); has(L,'8 / 25')
def t_history():
    L=boot(); L.execute('NS.TogglePanel("History")'); has(L,'show up here from now on'); check_layout(L)
    L.execute('NS.TogglePanel("Reputation")'); has(L,'Play 3 more matches here')
    L.execute(play(0,100,rep=300,hon=900,k=12,secs=600)+play(1,25,rep=100,hon=300,k=3,secs=600)); has(L,'Play 1 more match here')
    e=L.eval('NS.History()[1]'); assert (e.bg,e.res,e.rank,e.rep,e.honor,e.kills,e.len)==('Warsong Gulch','win',100,300,900,12,600),dict(e)
    L.execute(play(0,100,rep=200,hon=600,k=6,secs=600)); has(L,'Exalted in about 147 matches, 24.5 hours of play  (200 each)')   # (42000-12600)/200
    check_layout(L)
    L.execute('NS.TogglePanel("History")'); has(L,'67%'); has(L,'2 won, 1 lost'); has(L,'225'); has(L,'1,800'); has(L,'600 a match')
    has(L,'10:00 | +100 | +200 | +600 | 6'); check_layout(L)
    # honor spent, counter reset, reload in the middle, then finished
    L.execute('world={inside=true,id=489} fire("PLAYER_ENTERING_WORLD",false,false) hks=0 tick(6) honor=honor+50 hks=2 tick(6) SAVED=EasyPvPDB')
    n=L.eval('#NS.History()'); assert L.eval('NS.db.current.entry.honor')==50 and L.eval('NS.db.current.entry.kills')==2
    L.execute('fire("PLAYER_ENTERING_WORLD",false,true) tick(60) honor=honor+70 fire("PVP_MATCH_COMPLETE",0) world={inside=false} fire("PLAYER_ENTERING_WORLD",false,false) tick(6)')
    e=L.eval('NS.History()[#NS.History()]'); assert L.eval('#NS.History()')==n+1 and e.honor==120 and e.res=='win' and not e.partial and e.len==72,dict(e)
    # straight into the next one, then left early
    L.execute('world={inside=true,id=529} fire("PLAYER_ENTERING_WORLD",false,false) tick(30) fire("PVP_MATCH_COMPLETE",0) tick(1) fire("PLAYER_ENTERING_WORLD",false,false) tick(40) world={inside=false} fire("PLAYER_ENTERING_WORLD",false,false) tick(6)')
    assert L.eval("#NS.History()")==n+3; e=L.eval('NS.History()[#NS.History()]'); assert e.res is None and e.len==40
    # logged out inside, back in the city
    L.execute('world={inside=true,id=529} fire("PLAYER_ENTERING_WORLD",false,false) tick(9) world={inside=false} fire("PLAYER_ENTERING_WORLD",true,false) tick(9)'); assert L.eval('#NS.History()')==n+4 and L.eval('NS.db.current') is None
    L.execute('for i=1,320 do '+play(1,0)+' end'); assert L.eval('#NS.History()')==300
    L.execute('local s for _,f in ipairs(all) do s=s or f.s.OnMouseWheel and f end for i=1,400 do s.s.OnMouseWheel(s,-1) end'); check_layout(L)
def t_counters():
    IN_='world={inside=true,id=489} fire("PLAYER_ENTERING_WORLD",false,false) '; OUT='fire("PVP_MATCH_COMPLETE",0) tick(2) world={inside=false} fire("PLAYER_ENTERING_WORLD",false,false) tick(6) '
    last=lambda L: (lambda e:(e.kills,e.honor))(L.eval('NS.History()[#NS.History()]'))
    BACK='hks=503 honor=17000 '; ZERO='hks=0 honor=0 '; FIGHT='tick(60) hks=hks+20 honor=honor+300 tick(60) hks=hks+26 honor=honor+295 '
    L=boot(None,BACK); L.execute(IN_+FIGHT+OUT); assert last(L)==(46,595),last(L)
    # the counters read 0 on arrival: in the first match of a session, and in a later one
    for first in (True,False):
        L=boot(None,BACK); L.execute('' if first else IN_+FIGHT+OUT); L.execute('H,K=honor,hks '+ZERO+IN_+'tick(6) honor,hks=H,K '+FIGHT+OUT); assert last(L)==(46,595),last(L)
    # 0 for a moment in the middle, on the way out, and across a /reload
    L=boot(None,BACK); L.execute(IN_+FIGHT+'tick(6) H,K=honor,hks '+ZERO+'tick(11) honor,hks=H,K tick(6) hks=hks+3 '+OUT); assert last(L)==(49,595),last(L)
    L=boot(None,BACK); L.execute(IN_+FIGHT+'fire("PVP_MATCH_COMPLETE",0) tick(6) H,K=honor,hks '+ZERO+'world={inside=false} fire("PLAYER_ENTERING_WORLD",false,false) tick(6) honor,hks=H,K tick(20)'); assert last(L)==(46,595),last(L)
    L=boot(None,BACK); L.execute(IN_+FIGHT+'tick(6) H,K=honor,hks '+ZERO+'fire("PLAYER_ENTERING_WORLD",false,true) tick(6) honor,hks=H,K tick(6) hks=hks+3 '+OUT); assert last(L)==(49,595),last(L)
    # a new day starts during the match: the count goes on
    L=boot(None,BACK); L.execute(IN_+FIGHT+'tick(6) hks=0 tick(20) hks=4 tick(6) hks=9 '+OUT); assert last(L)[0]==46+9,last(L)
    # a match saved by 2.7.0 while it was running still ends well
    L=boot('EasyPvPDB={current={id=489,key="Me-Realm",start={kills=500,honor=16000,rep=1,rank=1},entry={bg="Warsong Gulch",t=1000000,len=0,kills=3,honor=1000}}}','world={inside=true,id=489} '+BACK); L.execute('hks=510 tick(6) '+OUT); assert last(L)[0]==10
    # wrong numbers already saved are dropped, right ones stay
    L=boot('EasyPvPDB={history={["Me-Realm"]={{bg="Warsong Gulch",t=1000000,len=1069,res="win",kills=549,honor=595},{bg="Alterac Valley",t=1000000,len=2400,res="win",kills=190},{bg="Warsong Gulch",t=1000000,len=1759,res="win",kills=81}}}}')
    assert [L.eval(f'NS.History()[{i}].kills') for i in (1,2,3)]==[None,190,81] and L.eval('NS.History()[1].honor')==595; L.execute('NS.TogglePanel("History") tick(1)'); has(L,'+595 | -'); check_layout(L)
def t_session():
    L=boot(); tip=lambda: (L.execute('NS.TogglePanel("Rank") tick(3)'), None)[1]
    tip(); has(L,'This session: +0 RP, +0 Honor')
    L.execute('tick(10) honor=honor+300 prog.renownReputationEarned=prog.renownReputationEarned+100 tick(3) honor=honor-250 tick(3) honor=honor+50 tick(3) NS.Draw.Rank()'); has(L,'This session: +100 RP, +350 Honor'); check_layout(L)
    L.execute('H=honor honor=0 tick(3) honor=H tick(3) fire("PLAYER_ENTERING_WORLD",false,true) tick(3) NS.Draw.Rank()'); has(L,'This session: +100 RP, +350 Honor')   # a gap and a /reload
    L.execute('fire("PLAYER_ENTERING_WORLD",true,false) tick(3) NS.Draw.Rank()'); has(L,'This session: +0 RP, +0 Honor')                                             # a new login
def t_journey():
    L=boot(None,'prog.renownLevel=9')
    L.execute('''
      local set=NS.PVP_SETS.Horde.WARRIOR[1]
      local slots={"HEAD","SHOULDER","CHEST","HAND","LEGS","FEET","WAIST","WRIST"}
      local sta={12,9,14,8,13,7,6,5}
      stats={}
      for q=1,2 do for i,id in ipairs(set[q]) do
        items[id]={name=(q==1 and "Blue " or "Epic ")..slots[i],slot="INVTYPE_"..slots[i],icon=1,class=4,sub=4,q=q+2,ilvl=60,req=60}
        stats["|Hitem:"..id.."|h"]={ITEM_MOD_STAMINA_SHORT=sta[i]+(q-1)*5,RESISTANCE0_NAME=100*q}
      end end
      C_Item.GetItemStats=function(l) return stats[l] end
      worn={} function GetInventoryItemLink(u,s) return worn[s] end
      honor=7800 bag={[20558]=12,[20559]=4,[274895]=30}
      NS.TogglePanel("Rewards","next") tick(2)''')
    has(L,'Blue CHEST'); has(L,'+14 Stamina. Need 1,550 Honor, 11 marks'); has(L,'4 wins cover the marks')
    has(L,'Darkspear marks are full'); check_layout(L)
    L.execute('H=bag[20559] bag[20559]=15 tick(2)'); has(L,"This week's bonus. 1,550 Honor to go")                          # nothing played yet
    L.execute('for i=1,3 do table.insert(NS.History(),{bg="Alterac Valley",t=1000000,len=600,res="win",honor=900}) table.insert(NS.History(),{bg="Warsong Gulch",t=1000000,len=600,res="win",honor=90}) end tick(2)')
    has(L,'Alterac Valley | Your fastest Honor. 1,550 Honor to go') if 'Alterac Valley | Your' in text(L) else has(L,'Your fastest Honor. 1,550 Honor to go'); assert L.eval('NS.Fastest().honor[1].bg')=='Alterac Valley'; has(L,'Alterac Valley'); check_layout(L)
    L.execute('bag[20559]=H for i=#NS.History(),1,-1 do table.remove(NS.History(),i) end tick(2)')
    scroll=lambda d: L.execute('for _,o in ipairs(all) do if o==NS.Rewards.page then o.s.OnMouseWheel(o,%d) end end' % d)
    seen=''
    for _ in range(6): seen+=text(L); check_layout(L); scroll(-1)
    assert 'Ready to buy, delays your goal' in seen and 'After the blue piece' in seen and 'Rank 13' in seen, seen
    for _ in range(9): scroll(1)
    L.execute('honor=20000 bag[20559]=15 tick(2)'); has(L,'Go buy it'); has(L,'Lady Palanseer'); check_layout(L)
    # wearing something better leaves the piece out; another stat lost is said
    L.execute('worn[5]="mine" stats.mine={ITEM_MOD_STAMINA_SHORT=30} worn[7]="legs" stats.legs={ITEM_MOD_STRENGTH_SHORT=9} tick(2)')
    hasnt(L,'Blue CHEST'); has(L,'lowers other stats'); has(L,'Blue LEGS'); check_layout(L)
    mapit='for _,o in ipairs(all) do if o.lab and o.lab.text=="Mark on map" and o:IsVisible() then o.s.OnClick(o) end end'
    L.execute(mapit); has(L,'Lady Palanseer, Hall of Legends, Orgrimmar','said'); L.execute('for _,o in ipairs(all) do if o.item and o:IsVisible() then o.s.OnMouseUp(o) end end')
    L.execute('NS.TogglePanel("Rank") tick(1)'); has(L,'Next purchase | Blue LEGS, '); check_layout(L); L.execute('NS.TogglePanel("Rewards","next")')
    L.execute('level=40 tick(2)'); has(L,'Nothing to work toward yet'); check_layout(L)
    L.execute('level=60 stats={} tick(2)'); has(L,'Loading...'); check_layout(L)
    C={}; p=solve(L.globals().EasyPvPPanel,C); t=solve(L.globals().EasyPvPPanelTab7,C); assert t[2]<=p[2],('tabs',t[2],p[2])
def t_fastest():
    def hist(*g): return 'EasyPvPDB={history={["Me-Realm"]={'+','.join('{bg="%s",t=1000000,len=%d,res=%s,honor=%d,rank=%d%s}'%(b,l,'"%s"'%r if r else 'nil',h,k,x) for b,l,r,h,k,x in g)+'}}}'
    W,A,D,V='Warsong Gulch','Arathi Basin','Darkspear Islands','Alterac Valley'
    wk=lambda bg: 'GetNumBattlegroundTypes=function() return 1 end C_PvP={GetBattlegroundInfo=function() return {isHoliday=true,battlegroundID=%d} end} '%{W:2,A:3,D:1157}[bg]
    get_=lambda L,k: [(e.bg,round(e.rate),e.n,bool(e.bonus)) for e in L.eval(f'NS.Fastest().{k}').values()]
    L=boot(); L.execute('NS.TogglePanel("Rank") tick(1)'); assert text(L).count('Not known yet')==2; has(L,'Finish 3 matches'); check_layout(L)
    # by hand: 4 wins of 10 min in Warsong, 4 losses of 15 min in Darkspear, half won over all: shares 6/8 and 2/8
    g=[(W,600,'win',580,150,'')]*4+[(D,900,'loss',200,25,'')]*4+[(V,1800,'win',1500,0,'')]*3
    L=boot(hist(*g),wk(W)); al=7/11; sw,sd=(4+4*al)/8,(4*al)/8
    assert get_(L,'honor')==[(W,3480,4,False),(V,3000,3,False),(D,800,4,False)],get_(L,'honor')
    assert get_(L,'rank')==[(W,round((sw*150+(1-sw)*35)*6),4,True),(D,round((sd*100+(1-sd)*25)*4),4,False)],get_(L,'rank')         # Alterac Valley pays none
    L.execute('NS.TogglePanel("Rank") tick(1)'); has(L,'About 3,480 an hour'); has(L,'an hour, bonus this week'); check_layout(L)
    # the bonus moves on: old matches keep their Honor, but not their bonus Rank Points
    L=boot(hist(*g),wk(D)); assert get_(L,'rank')[0]==(W,round((sw*100+(1-sw)*25)*6),4,False)
    even=[(W,900,'win',1,150,''),(W,900,'loss',1,35,'')]*3+[(D,960,'win',1,25,''),(D,960,'loss',1,0,'')]*3
    assert [get_(boot(hist(*even),wk(b)),'rank')[0][0] for b in (W,D)]==[W,D]                                       # the bonus decides a close call, pay at the cap does not
    # left early, joined late, Honor full, and only the latest 20 count
    L=boot(hist(*([(A,600,'win',9000,100,'')]*5+[(A,600,'loss',100,25,'')]*20+[(A,600,None,5000,0,''),(A,600,'win',5000,100,',partial=true')]+[(D,600,'win',0,100,',full=true')]*3)),wk(W))
    assert get_(L,'honor')==[(A,600,20,False)] and get_(L,'rank')[0][0]==D; assert L.eval('NS.Fastest().more["Warsong Gulch"]')==3 and L.eval('NS.Fastest().more["Arathi Basin"]') is None
    L.execute('NS.TogglePanel("Rank") tick(1)'); has(L,'About 600 an hour, no other to compare yet'); check_layout(L)
    for i in range(1,len(list(L.globals().all.values()))+1): L.execute(f'local o=all[{i}] if o.s.OnEnter and o.tmpl=="InsetFrameTemplate" then lines={{}} GameTooltip.AddLine=function(_,t) lines[#lines+1]=t end o.s.OnEnter(o) TIPS=(TIPS or "")..table.concat(lines,"|").."#" end')
    t=[x for x in L.eval('TIPS').split('#') if not x.startswith('Battlegrounds to')]; assert t[0]=='Honor an hour, for you|Arathi Basin: about 600, from 20 matches|Warsong Gulch: play 3 more matches to compare it|Alterac Valley: play 3 more matches to compare it',t; assert 'Alterac' not in t[1] and t[1].startswith('Rank Points an hour, for you|Darkspear'),t
    # nothing to gain: at the Honor limit, the weekly cap, the top rank; a match at the limit is marked
    L.execute('honor=25000 prog.renownLevel=3 prog.renownReputationEarned=0 tick(1)'); has(L,'Your Honor is full'); has(L,"You are at this week's cap"); check_layout(L); L.execute('prog.renownLevel=14 prog.renownLevelThreshold=0 tick(1)'); has(L,'You have the highest rank'); check_layout(L)
    L.execute(play(0,0)); assert L.eval('NS.History()[#NS.History()].full') is True; L.execute('honor=100 '+play(0,0)); assert L.eval('NS.History()[#NS.History()].full') is None
    L.execute('prog=nil side=nil honor=SECRET tick(1)'); check_layout(L)
def t_weekly():
    L=boot(None,'prog.weekNumber=3'); assert L.eval('asked[96912] and asked[96921]')           # week 4 is out
    L.execute('NS.TogglePanel("Weekly") tick(1)'); has(L,'Do next: Week 1'); has(L,'Pick it up from Wizzik'); has(L,'Field of Honor | Rank Points'); has(L,'Week 1 | Win 10 duels | +500 | Pick it up'); check_layout(L)
    has(L,'Week 2 | Complete 3 Warsong Gulch battles | +500 | after week 1'); has(L,'Week 5 | Kill 25 enemies in Arathi Basin | +750 | in 1d 3h'); has(L,'Week 6 | Complete 3 Darkspear Islands battles | +750 | in 8 days'); has(L,'Week 9 | Kill 200 players in Alterac Valley | +1,000 | in 29 days')
    L.execute('qdone={true,true} qlog[3]={8,25} tick(1)'); has(L,'Do next: Week 3'); has(L,'8 / 25\n'); has(L,'+500 | 8 / 25'); has(L,'Week 4 | Complete 3 Arathi Basin battles | +750 | after week 3'); hasnt(L,'fit under'); check_layout(L)
    L.execute('NS.TogglePanel("Rank")'); has(L,'Weekly quest | Week 3: '); check_layout(L)
    L.execute('NS.TogglePanel("Weekly") qlog[3]={25,25} prog.renownLevel=2 prog.renownReputationEarned=750 tick(1)'); has(L,'Hand it in to Wizzik'); has(L,'| Hand it in'); has(L,'Only 300 Rank Points fit'); check_layout(L)   # 1650+750 of 2700
    L.execute('qlog={} qdone[3]=true qdone[4]=true tick(1)'); has(L,'you are up to date'); has(L,'Honor does not: it is for buying gear.'); check_layout(L); L.execute('NS.TogglePanel("Rank")'); has(L,'All done for now')
    L.execute('prog.weekNumber=8 for i=5,8 do qdone[i]=true end quests[9]={0,5,"Alterac Valley battles completed",1250} NS.TogglePanel("Weekly") tick(1)'); has(L,'Week 9 | Kill 200 players in Alterac Valley | +1,250 | Pick it up'); has(L,'These quests pay Rank Points, which raise your rank. The 300 Honor does not.'); check_layout(L)
    L.execute('for i=9,10 do qdone[i]=true end tick(1)'); has(L,'You finished all ten')
    L.execute('qdone={} level=42 tick(1)'); has(L,'need level 60'); L.execute('prog.weekNumber=SECRET tick(1)'); has(L,'Week 1'); L.execute('C_QuestLog.IsQuestFlaggedCompleted=function() return SECRET end C_QuestLog.GetQuestObjectives=function() return SECRET end tick(1)'); has(L,'Win 10 duels')
    L=boot(); L.execute('qdone={true,true,true,true} qlog[5]={8,25} '+AB); has(L,'Weekly quest | 8 / 25'); check_layout(L); L.execute('qlog[5]={25,25} tick(1)'); has(L,'done, hand it in')
    L.execute('world={inside=true,id=489} fire("PLAYER_ENTERING_WORLD",false,false) tick(1)'); hasnt(L,'Weekly quest')
FULL="CUM={[0]=0,750,1650,2700,3900,5250,6750,8400,10200,12150,14250,16600,19100,21750,24750} "
def road(L): return {int(e.rank):e for e in L.eval('NS.ReadRoad(NS.ReadRank())').values() if hasattr(e,'keys')}
def t_road():
    import datetime
    RESET=lambda y,m,d,h=16: int(datetime.datetime(y,m,d,h,tzinfo=datetime.timezone.utc).timestamp())
    at=lambda t,left: f'server={t-left} C_DateAndTime.GetSecondsUntilWeeklyReset=function() return {left} end '
    dec24=at(RESET(2026,12,29),5*86400)
    # the calendar against the game's own event table: the same rotation, in every week and region
    ev={}
    for r in csv.DictReader(open(f'{DB}/Holidays.csv',encoding='utf8')):
        n={'462':'Darkspear Islands','23':'Arathi Basin','25':'Warsong Gulch'}.get(r['HolidayNameID'])
        if n and r['Looping']=='1':
            v=int(r['Date_0']); assert (r['Duration_0'],r['Duration_1'])==('168','336'); ev[n]=datetime.datetime(2000+(v>>24&31),(v>>20&15)+1,(v>>14&63)+1,tzinfo=datetime.timezone.utc)
    assert len(ev)==3; L=boot(None,dec24)
    for weeks in range(0,80):
        tue=ev['Darkspear Islands']+datetime.timedelta(weeks=weeks); want=next(n for n,d in ev.items() if ((tue-d).days//7)%3==0)
        for off in (15,16,28,39+0):                                                     # Americas in summer and winter, Europe, Asia
            L.execute(at(int((tue+datetime.timedelta(weeks=1,hours=off)).timestamp()),3600*(1+weeks%160))); assert L.eval('NS.BonusWeeks(1)[1].bg')==want,(tue,off,want)
    L=boot(None,FULL+dec24+'prog.renownLevel=11 prog.renownReputationEarned=0 prog.renownLevelThreshold=2500 prog.currentWeekProgressiveMaxLevel=12 prog.weekNumber=7 for i=1,7 do qdone[i]=true end')
    L.execute('NS.TogglePanel("Road to 14") tick(1)'); check_layout(L)
    has(L,'Bonus battleground this week\n'); has(L,'Win 150, loss 35, until Dec 29'); has(L,'Dec 29')
    t=text(L); assert [t.count(x) for x in ('Warsong Gulch','Darkspear Islands','Arathi Basin')]==[2,2,1],t       # Dec 22, 29, Jan 5, 12, 19
    has(L,"This week's goal, after weeklies"); has(L,'15 wins, or 10 bonus wins'); has(L,'2,500 | 15 | 10 | 24 | Open'); has(L,'Epic helm, chest | 5,150 | 42 | 28 | 67 | ~Dec 29'); has(L,'~Jan 5'); has(L,'11 | Rank 11 | War mount | Reached'); has(L,'1,000 points from 1 weekly')
    # the guide's own numbers: from zero after all 8 quests, winning half
    L=boot(None,FULL+dec24+'prog.renownLevel=0 prog.renownReputationEarned=0 prog.renownLevelThreshold=750 prog.currentWeekProgressiveMaxLevel=12 prog.weekNumber=7'); R=road(L)
    for k,w,b,n in ((6,13,9,20),(7,29,20,47),(8,47,32,76),(9,67,45,107),(10,88,59,140),(11,111,74,178),(12,136,91,218),(13,163,109,260),(14,193,129,308)): assert (R[k].wins,R[k].bonus,R[k].battles)==(w,b,n),(k,dict(R[k]))
    # and week by week, from one week's cap to the next with that week's quest
    caps=(0,3,5,6,7,8,9,11,12,13,14); T=[0,750,1650,2700,3900,5250,6750,8400,10200,12150,14250,16600,19100,21750,24750]
    for wk,(w,b) in enumerate(((22,15),(21,14),(10,7),(9,6),(11,7),(12,8),(37,25),(15,10),(27,18),(30,20)),1):
        L.execute(f'prog.weekNumber={wk-1} prog.currentWeekProgressiveMaxLevel={caps[wk]} prog.renownLevel={caps[wk-1]} prog.renownReputationEarned=0 qdone={{}} for i=1,{min(wk,8)-(wk<9)} do qdone[i]=true end for i=9,10 do qdone[i]=true end'); e=road(L)[caps[wk]]
        assert (e.wins,e.bonus,e.opens)==(w,b,0),(wk,dict(e))
    L.execute('NS.TogglePanel("Road to 14") prog.renownLevel=12 prog.currentWeekProgressiveMaxLevel=12 prog.weekNumber=7 tick(1)'); has(L,'Rank 12 reached'); has(L,'Rank 13 opens around Dec 29'); check_layout(L)
    L.execute('prog.renownLevel=14 prog.renownLevelThreshold=0 tick(1)'); has(L,'Highest rank reached'); check_layout(L)
    L.execute('prog.renownLevel=2 prog.renownLevelThreshold=1050 level=40 NS.db.records["Me-Realm"]={w=7,l=3} tick(1)'); has(L,'At 70%'); has(L,'your win rate'); hasnt(L,'weeklies'); check_layout(L)
    L.execute('prog.renownLevel=4 prog.renownReputationEarned=440 prog.renownLevelThreshold=1350 prog.weekNumber=7 level=60 qdone={true,true,true,true} NS.db.records["Me-Realm"]={w=2,l=4} tick(1)'); has(L,'116 wins, or 77 bonus wins'); check_layout(L)
    # what the game marks as this week's comes first; secret or missing values leave the page standing
    L.execute('function GetNumBattlegroundTypes() return 2 end C_PvP={GetBattlegroundInfo=function(i) return {isHoliday=i==2,battlegroundID=i==2 and 3 or 2} end} tick(1)'); assert L.eval('NS.BonusWeeks(1)[1].bg')=='Arathi Basin'
    L.execute('C_PvP.GetBattlegroundInfo=function() return {isHoliday=SECRET,battlegroundID=SECRET} end tick(1)'); assert L.eval('NS.BonusWeeks(1)[1].bg')=='Warsong Gulch'
    L.execute('C_DateAndTime.GetSecondsUntilWeeklyReset=function() return SECRET end side=nil tick(1)'); has(L,'Not available yet'); check_layout(L); L.execute('EasyPvPMinimapButton.s.OnEnter(EasyPvPMinimapButton) prog=nil tick(1)'); check_layout(L); has(L,'24,750')
    tabs=[L.globals()[f'EasyPvPPanelTab{i}'].lab.text for i in range(1,8)]; assert tabs==['Overview','Weekly','Road to 14','Rewards','Gear','Reputation','History'] and not L.globals().EasyPvPPanelTab8,tabs
    for i,p in enumerate(('Rank','Weekly','Road to 14','Rewards','Gear','Reputation','History'),1): L.execute(f'EasyPvPPanelTab{i}.s.OnClick()'); assert [k for k,v in L.eval('NS.Pages').items() if v.shown]==[p]
    C={}; p=solve(L.globals().EasyPvPPanel,C); assert solve(L.globals().EasyPvPPanelTab7,C)[2]<=p[2]          # all the tabs fit under the window
MARKITEMS="for id,icon in pairs({[20558]=134420,[20559]=133282,[20560]=133308,[274895]=237427}) do items[id]={name='Mark',icon=icon,q=1} end "
def t_marks():
    ids={r['ID']:r for r in csv.DictReader(open(f'{DB}/ItemSparse.csv',encoding='utf8'))}
    L=boot(None,MARKITEMS+'bag={[20558]=12,[20559]=30,[274895]=3} banked={[20558]=5,[274895]=27}')
    for bg,i in L.eval('NS.MARKS').items(): assert ids[str(i)]['Display_lang']==bg+' Mark of Honor' and ids[str(i)]['MaxCount']==str(L.eval('NS.MARKS_MAX')),bg
    L.execute('NS.TogglePanel("Rank") tick(1)'); check_layout(L)
    got=lambda: [plain(c.count.text) for c in L.eval('NS.Pages.Rank.marks').values()]
    assert [c.name.text for c in L.eval('NS.Pages.Rank.marks').values()]==['Warsong','Arathi','Darkspear','Alterac']
    assert got()==['12 / 30','30 / 30','3 / 30','0 / 30'],got()                          # bags only
    has(L,'In your bank: 5 Warsong, 27 Darkspear')
    L.execute('bag={[20558]=13} banked={[20558]=17,[20559]=30,[274895]=30,[20560]=30} tick(1)'); assert got()[:2]==['13 / 30','0 / 30']; check_layout(L)   # a new mark shows by itself, longest bank line fits
    L.execute('banked={} prog=nil tick(1)'); hasnt(L,'In your bank'); assert got()[0]=='13 / 30'; check_layout(L)
    L.execute('C_Item.GetItemCount=function() return SECRET end tick(1)'); assert got()==['-']*4; check_layout(L)
SIM=r'''
-- A character with bags whose items move the way the game moves them: a moment after the click, and locked until then
inv, bags, inst, lock, cursor, moves, dead, casting, dual = {}, {[0]={},{},{},{},{}}, {}, {}, nil, {}, false, nil, true
size={[0]=16,16,0,0,0} shift=false
local function thing(id) return id and items[inst[id].item] end
function link(id) return "|cffa335ee|Hitem:"..inst[id].item..":"..id.."|h["..thing(id).name.."]|h|r" end
local function idof(l) return type(l)=="number" and l or tonumber(l:match("item:(%d+)")) end
local loc={CreateFromEquipmentSlot=function(_,s) assert(inv[s]) return {inv=s} end,CreateFromBagAndSlot=function(_,b,s) assert(bags[b][s]) return {b=b,s=s} end} ItemLocation=loc
local function at(p) if p.inv then return inv[p.inv] end return bags[p.b][p.s] end
C_Item.GetItemGUID=function(p) return "Item-"..assert(at(p)) end
local old=C_Item.GetItemInfoInstant C_Item.GetItemInfoInstant=function(l) return old(idof(l)) end
C_Item.GetItemInfo=function(l) local i=items[idof(l)]; return i.name,l,i.q,i.ilvl,i.req end
function GetInventoryItemLink(u,s) return inv[s] and link(inv[s]) end
function IsInventoryItemLocked(s) return lock["i"..s] or false end
function CursorHasItem() return cursor~=nil end function GetCursorInfo() if cursor then return "item" end return money_on_cursor end
function ClearCursor() if cursor then lock[cursor.key]=nil end cursor=nil end
local function fits(id,s) local k=thing(id).slot:gsub("INVTYPE_","")
 local m={HEAD={1},NECK={2},SHOULDER={3},CLOAK={15},CHEST={5},ROBE={5},WRIST={9},HAND={10},WAIST={6},LEGS={7},FEET={8},FINGER={11,12},TRINKET={13,14},WEAPON={16,17},["2HWEAPON"]={16},WEAPONMAINHAND={16},WEAPONOFFHAND={17},SHIELD={17},HOLDABLE={17},RANGED={18},RANGEDRIGHT={18},THROWN={18},RELIC={18}}
 for _,x in ipairs(m[k] or {}) do if x==s then return true end end return false end
local function free() for b=0,4 do for s=1,size[b] do if not bags[b][s] and not lock["b"..b.."."..s] then return b,s end end end end
local function put(p,id) if p.inv then inv[p.inv]=id else bags[p.b][p.s]=id end end
local function place(p,key)
 assert(not combat and not dead,"moved gear in combat or dead")
 local c=cursor
 if not c then if lock[key] or not at(p) then return end cursor={p=p,key=key,id=at(p)} lock[key]=true return end
 if c.key==key then lock[key]=nil cursor=nil return end
 if lock[key] then return end
 if p.inv then assert(fits(c.id,p.inv),"wrong slot") end
 if c.p.inv and at(p) and not fits(at(p),c.p.inv) then return end
 lock[key]=true cursor=nil moves[#moves+1]=c.key..">"..key
 C_Timer.After(lag or 0.4,function() lock[key]=nil lock[c.key]=nil
  local off = p.inv==16 and thing(c.id).slot=="INVTYPE_2HWEAPON" and inv[17] and 17 or p.inv==17 and inv[16] and thing(inv[16]).slot=="INVTYPE_2HWEAPON" and 16
  local other=at(p) put(p,c.id) put(c.p,other)
  if off then local b,s=free() if not b then put(p,other) put(c.p,c.id) return end bags[b][s]=inv[off] inv[off]=nil end end)
end
function PickupInventoryItem(s) place({inv=s},"i"..s) end
C_Container={GetContainerNumSlots=function(b) return size[b] end,GetContainerItemLink=function(b,s) return bags[b][s] and link(bags[b][s]) end,
 GetContainerItemID=function(b,s) return bags[b][s] and inst[bags[b][s]].item end,PickupContainerItem=function(b,s) place({b=b,s=s},"b"..b.."."..s) end,
 GetContainerItemInfo=function(b,s) local id=bags[b][s]; return id and {isLocked=lock["b"..b.."."..s] or false,isBound=not inst[id].unbound} end,
 GetContainerNumFreeSlots=function(b) local n=0 for s=1,size[b] do if not bags[b][s] then n=n+1 end end return n,0 end}
C_PaperDollInfo={CursorCanGoInSlot=function(s) return cursor~=nil and fits(cursor.id,s) end,GetInventorySlotInfoForInvSlot=function(s) return s,136516 end}
C_PlayerInfo={CanUseItem=function(id) return not items[id].no end} function CanDualWield() return dual end
function UnitIsDeadOrGhost() return dead end function UnitCastingInfo() return casting end function UnitChannelInfo() end
function make(id,item) inst[id]={item=item} return id end
for id,x in pairs({[1]={"Old Helm","HEAD"},[2]={"PvP Helm","HEAD"},[3]={"Ring A","FINGER"},[4]={"Ring B","FINGER"},[5]={"Old Sword","WEAPON"},[6]={"Old Shield","SHIELD"},[7]={"PvP Greatsword","2HWEAPON"},
 [8]={"Old Trinket","TRINKET"},[9]={"PvP Trinket","TRINKET"},[10]={"PvP Chest","ROBE"},[11]={"Old Chest","CHEST"},[12]={"Potion",""},[13]={"Mage Hat","HEAD"},[14]={"PvP Cloak","CLOAK"}}) do
 items[id]={name=x[1],slot=x[2]=="" and "" or "INVTYPE_"..x[2],icon=134420,class=4,sub=0,kind="",q=4,ilvl=50+id,req=60} make(id,id) end
items[13].no=true
inv={[1]=1,[5]=11,[11]=3,[12]=4,[13]=8,[16]=5,[17]=6} bags[0]={2,7,9,10,12,13,14}
function worn() local t={} for s=1,18 do t[#t+1]=inv[s] and s..":"..inv[s] or nil end return table.concat(t," ") end
function count() local n=0 for _ in pairs(inv) do n=n+1 end for b=0,4 do for s=1,size[b] do if bags[b][s] then n=n+1 end end end return n end
'''
def t_swap():
    slots={1:'Head',5:'Chest',15:'Back',11:'Finger 1',12:'Finger 2',13:'Trinket 1',16:'Main hand',17:'Off hand'}
    def click(L,label,btn='LeftButton'):
        o=[o for o in L.globals().all.values() if visible(o) and o.s.OnClick and ((o.lab and o.lab.text==label) or (o.name and not isinstance(o.name,str) and o.parent.tmpl!='BackdropTemplate' and plain(o.top.text).split('  ')[0]==label))]; assert len(o)==1,(label,len(o)); o[0].s.OnClick(o[0],btn)
    def rows(L): return [o.name.text for o in L.globals().all.values() if o.parent is not None and o.name and not isinstance(o.name,str) and visible(o) and o.parent.tmpl=='BackdropTemplate']
    def choose(L,label,name):
        click(L,label); o=[o for o in L.globals().all.values() if visible(o) and o.name and not isinstance(o.name,str) and o.parent.tmpl=='BackdropTemplate' and o.name.text==name]; assert len(o)==1,(label,name,rows(L)); o[0].s.OnClick(o[0]); check_layout(L)
    W=lambda L: L.eval('worn()'); START='1:1 5:11 11:3 12:4 13:8 16:5 17:6'
    def ready():
        L=boot(None,SIM); L.execute('NS.TogglePanel("Gear") tick(1)'); return L
    L=ready(); check_layout(L); has(L,'Pick your PvP gear below'); click(L,'Put on PvP gear'); assert 'pick your PvP gear' in L.eval('(said())'); assert W(L)==START
    click(L,'Head'); assert rows(L)==['PvP Helm','Old Helm'],rows(L); check_layout(L); click(L,'Head'); assert rows(L)==[]        # only what goes there and can be worn, best first
    for s,n in (('Head','PvP Helm'),('Chest','PvP Chest'),('Back','PvP Cloak'),('Trinket 1','PvP Trinket'),('Main hand','PvP Greatsword'),('Finger 1','Ring B'),('Finger 2','Ring A')): choose(L,s,n)
    n=L.eval('count()'); click(L,'Put on PvP gear'); L.execute('tick(6)'); on='1:2 5:10 11:4 12:3 13:9 15:14 16:7'
    assert W(L)==on,W(L); has(L,'Your PvP gear is on'); check_layout(L); assert L.eval('count()')==n and 'your PvP gear is on' in L.eval('(said())')
    click(L,'Switch back'); L.execute('tick(6)'); assert W(L)==START,W(L); assert L.eval('count()')==n; has(L,'Your other gear is on'); assert 'could not' not in L.eval('(said())') and 'not in your bags' not in L.eval('(said())')
    # by itself, into and out of a battleground, over and over; a /reload inside changes nothing
    ENTER='world={inside=true,id=489} fire("PLAYER_ENTERING_WORLD",false,false) '; LEAVE='world={inside=false} fire("PLAYER_ENTERING_WORLD",false,false) '
    for _ in range(3):
        L.execute(ENTER+'tick(8)'); assert W(L)==on,W(L)
        L.execute('fire("PLAYER_ENTERING_WORLD",false,true) tick(4)'); assert W(L)==on
        L.execute(LEAVE+'tick(8)'); assert W(L)==START,W(L)
    L.execute(ENTER+'tick(8) NS.SwapGear() tick(6)'); assert W(L)==START; L.execute('fire("PLAYER_ENTERING_WORLD",false,true) tick(4)'); assert W(L)==START; L.execute(LEAVE+'tick(4)'); assert W(L)==START   # your own click counts
    L.execute(ENTER+'tick(8)'); L.execute(LEAVE+'combat=true tick(5)'); assert W(L)==on; has(L,'Swaps as soon as combat ends'); check_layout(L); L.execute('combat=false tick(6)'); assert W(L)==START   # waits for combat
    L.execute(ENTER+'dead=true tick(3) dead=false casting="Hearthstone" tick(3)'); assert W(L)==START; L.execute('casting=nil money_on_cursor="money" tick(3)'); assert W(L)==START; L.execute('money_on_cursor=nil tick(6)'); assert W(L)==on
    L.execute(LEAVE+'lag=1.7 tick(12)'); assert W(L)==START,W(L); L.execute('lag=nil')                                                  # a slow server
    L.execute('combat=true NS.SwapGear() tick(1) NS.SwapGear() combat=false tick(4)'); assert W(L)==START and L.eval('NS.db.gear["Me-Realm"].before') is None    # changed your mind
    L.execute('EasyPvPDB.gearAuto=false '+ENTER+'tick(6)'); assert W(L)==START; L.execute(LEAVE+'tick(4) EasyPvPDB.gearAuto=true')
    # saved between sessions, also halfway
    L.execute(ENTER+'tick(8)'); G=L.eval('NS.db.gear["Me-Realm"]'); assert G.before[17] and G.before[15] is False and G.inside
    # new pick while wearing it goes on, and the old one still comes back
    L.execute('make(20,2) bags[0][12]=20 items[2].ilvl=70 tick(1)')
    click(L,'Head'); two=[o for o in L.globals().all.values() if visible(o) and o.name and not isinstance(o.name,str) and o.parent.tmpl=='BackdropTemplate' and o.name.text=='PvP Helm' and o.item.guid=='Item-20']; two[0].s.OnClick(two[0]); L.execute('tick(4)'); assert '1:20 ' in W(L),W(L)      # the same helm with another enchant
    L.execute(LEAVE+'tick(8)'); assert W(L)==START,W(L)
    # shield with a two-hander: said so, and not worn; in the bank: named, the rest goes on
    choose(L,'Off hand','Old Shield'); has(L,'not used with a two-hander'); L.execute('for s=1,16 do if bags[0][s]==9 then bags[0][s]=nil end end tick(1)'); has(L,'not in your bags'); check_layout(L)
    L.execute('NS.SwapGear() tick(8)'); assert '13:8' in W(L) and '1:20' in W(L) and '16:7' in W(L); assert 'not in your bags: ' in L.eval('(said())'); L.execute('NS.SwapGear() tick(8)'); assert W(L)==START,W(L)
    # bags full: a two-hander can't push out the shield; it ends by itself, nothing is lost
    click(L,'Clear'); has(L,'Pick your PvP gear below'); choose(L,'Main hand','PvP Greatsword'); L.execute('size={[0]=0,0,0,0,0} size[0]=16 for s=1,16 do bags[0][s]=bags[0][s] or make(100+s,12) end'); n=L.eval('count()')
    L.execute('NS.SwapGear() tick(25)'); assert W(L)==START and L.eval('count()')==n; assert 'are your bags full?' in L.eval('(said())'); L.execute('NS.SwapGear() tick(5)'); assert W(L)==START
    # right-click clears; wear it all; nothing to switch back to
    click(L,'Main hand','RightButton'); click(L,"Use what I'm wearing"); has(L,'Your PvP gear is on'); check_layout(L); L.execute('NS.SwapGear() tick(2)'); assert 'already wearing' in L.eval('(said())'); m=L.eval('#moves'); L.execute(ENTER+'tick(5) '+LEAVE+'tick(5)'); assert L.eval('#moves')==m
    # one hand each way: weapon and shield for PvP, two-hander before
    L=boot(None,SIM+'inv[16]=7 inv[17]=nil bags[0][2]=5 bags[0][8]=6 '); L.execute('NS.TogglePanel("Gear") tick(1)'); choose(L,'Main hand','Old Sword'); choose(L,'Off hand','Old Shield'); a=W(L); L.execute('NS.SwapGear() tick(6)'); assert W(L).endswith('16:5 17:6'),W(L); L.execute('NS.SwapGear() tick(6)'); assert W(L)==a,W(L)
    # an empty slot gets empty again
    L=boot(None,SIM); L.execute('NS.TogglePanel("Gear") tick(1)'); choose(L,'Back','PvP Cloak'); L.execute('shift=true EasyPvPMinimapButton.s.OnClick(EasyPvPMinimapButton,"LeftButton") shift=false tick(4)'); assert '15:14' in W(L); L.execute('SlashCmdList.EASYPVP("swap") tick(4)'); assert W(L)==START
    # a new session while the swap was cut short finishes it
    L=boot('EasyPvPDB={gear={["Me-Realm"]={picks={[1]={guid="Item-2",link="|Hitem:2:2|h[PvP Helm]|h"}},target="on"}}}',SIM); L.execute('tick(5)'); assert W(L).startswith('1:2 ')
    # items unknown just after loading, then secret values and missing functions
    L=boot('EasyPvPDB={gear={["Me-Realm"]={picks={[1]={guid="Item-2",link="|Hitem:2:2|h[PvP Helm]|h"}}}}}',SIM); L.execute('g=C_Item.GetItemGUID C_Item.GetItemGUID=function() end '+ENTER+'tick(3)'); assert W(L)==START; L.execute('C_Item.GetItemGUID=g tick(4)'); assert W(L).startswith('1:2 ')
    L.execute('C_Item.GetItemGUID=function() return SECRET end GetInventoryItemLink=function() return SECRET end NS.TogglePanel("Gear") tick(2) NS.SwapGear() tick(20)'); check_layout(L)
    L=boot(); L.execute('NS.TogglePanel("Gear") tick(1)'); check_layout(L); L.execute('NS.SwapGear()')
STATS=r'''
-- The stats as the game gives them: attack power as base, gains and losses; spell power by school from 2 (Holy) to 7 (Arcane)
function UnitHealthMax(u) assert(u=="player") return hp end function UnitPowerMax(u,k) assert(u=="player" and k==0) return mp end
function UnitAttackPower() return ap[1],ap[2],ap[3] end function UnitRangedAttackPower() return rap,0,0 end
function GetSpellBonusDamage(s) assert(s>=2 and s<=7) return s==school and sp+extra or sp end function GetSpellBonusHealing() return heal end
function GetCritChance() return crit[1] end function GetRangedCritChance() return crit[2] end function GetSpellCritChance() return crit[3] end
function UnitArmor() return 1,armor,1,1 end
hp,mp,ap,rap,sp,school,extra,heal,crit,armor=4210,0,{900,150,-50},320,0,5,0,0,{21.449,18,0},5120
'''
def t_stats():
    def shown(L): return [(plain(c.label.text),plain(c.value.text)) for c in L.globals().all.values() if c.label and c.value and not isinstance(c.label,str) and visible(c) and visible(c.label)]
    def see(pre):
        L=boot(None,SIM+STATS+pre); L.execute('NS.TogglePanel("Gear") tick(1)'); check_layout(L); return L,shown(L)
    L,got=see(''); assert got==[('Health','4,210'),('Attack power','1,000'),('Crit','21.4%'),('Armor','5,120')],got        # no mana or spell power on a warrior
    L.execute('hp=4510 ap={900,300,0} tick(1)'); assert shown(L)[:2]==[('Health','4,510'),('Attack power','1,200')]               # follows a gear change by itself
    L,got=see('class="MAGE" mp=6800 ap={40,0,0} sp=212 extra=20 heal=212 crit={4,4,12.96} armor=900'); assert got==[('Health','4,210'),('Mana','6,800'),('Attack power','40'),('Spell power','212'),('Crit','13.0%'),('Armor','900')],got
    o=next(c.parent for c in L.globals().all.values() if c.label and not isinstance(c.label,str) and c.label.text=='Health'); L.globals().STRIP=o; t=tip(L,'STRIP'); assert '   Your best school: 232' in t and '   Spells: 13.0%' in t,t
    L,got=see('class="PRIEST" mp=99999 hp=99999 ap={9999,0,0} sp=9999 heal=99999 crit={4,4,100} armor=99999'); assert len(got)==7 and ('Healing','99,999') in got,got     # the most there can be, and it fits
    L,got=see('class="HUNTER" mp=3000 ap={500,0,0} rap=1400'); assert ('Ranged power','1,400') in got and 'Attack power' not in dict(got) and 'Spell power' not in dict(got),got
    L,got=see('class="MAGE" hp=SECRET mp=SECRET ap={SECRET,SECRET,SECRET} sp=SECRET extra=nil school=0 heal=SECRET crit={SECRET,SECRET,SECRET} armor=SECRET'); assert len(got)==6 and {v for _,v in got}=={'-'},got
    L=boot(); L.execute('NS.TogglePanel("Gear") tick(1)'); assert {v for _,v in shown(L)}=={'-'}; check_layout(L)                                                     # a client without these functions
ENCH=r'''
-- Worn gear as links with the enchant in them, and the talent window's points: { tree name, points }
gearlist={} trees=nil
function wear(slot,kind,enchant) local id=90000+slot items[id]={name="Thing",slot="INVTYPE_"..kind,icon=134420,class=4,sub=0,kind="",q=4,ilvl=60,req=60} gearlist[slot]="|cffa335ee|Hitem:"..id..":"..(enchant or "").."::::::60|h[Thing]|h|r" end
C_Item.GetItemInfoInstant=(function(old) return function(l) return old(type(l)=="number" and l or tonumber(l:match("item:(%d+)"))) end end)(C_Item.GetItemInfoInstant)
function GetInventoryItemLink(u,s) return gearlist[s] end
C_SpecializationInfo={GetActiveSpecGroup=function() return 2 end,GetCombatConfigIDForSpecGroup=function(g) assert(g==2) return 77 end}
C_Traits={GetConfigInfo=function(c) assert(c==77) return trees and {treeIDs={9}} end,
 GetGroupDisplayInfoByTreeID=function(t) assert(t==9) local o={} for i,x in ipairs(trees) do o[i]={groupID=500+i,displayName=x[1]} end return o end,
 GetGroupCurrencyInfo=function(c,ids) local o={} for i=#ids,1,-1 do o[#o+1]={traitNodeGroupID=ids[i],currencyInfos={{spent=trees[ids[i]-500][2]}}} end return o end}
'''
def t_enchantdata():
    '''each pick against the game: the spell puts that enchant on, it goes on that slot, and it takes those materials'''
    R=lambda n,k: {r[k]:r for r in csv.DictReader(open(f'{DB}/{n}.csv',encoding='utf8'))}
    E,eq,reag,names,it=R('SpellItemEnchantment','ID'),R('SpellEquippedItems','SpellID'),R('SpellReagents','SpellID'),R('SpellName','ID'),R('ItemSparse','ID')
    put,make,uses,pts={},{},{},{}; fx=R('ItemEffect','ID')
    for r in csv.DictReader(open(f'{DB}/SpellEffect.csv',encoding='utf8')):
        pts.setdefault(r['SpellID'],set()).add(int(float(r['EffectBasePointsF'])))
        if r['Effect']=='53': put[r['SpellID']]=r['EffectMiscValue_0']
        if r['Effect']=='24': make.setdefault(r['EffectItemType'],[]).append(r['SpellID'])
    for r in csv.DictReader(open(f'{DB}/ItemXItemEffect.csv',encoding='utf8')): uses.setdefault(fx[r['ItemEffectID']]['SpellID'] if r['ItemEffectID'] in fx else '',[]).append(r['ItemID'])
    L=boot(); G=L.globals(); nums=lambda s: sorted(map(int,re.findall(r'\d+',s)))
    for i,t in L.eval('NS.ENCHANTS').items():
        e=E[str(i)]; assert '$' not in t,t
        if t[0]=='+' and '$' in e['Name_lang']: assert set(nums(t))<={int(e[f'EffectPointsMin_{k}']) for k in range(3)}|{v for k in range(3) for v in pts.get(e[f'EffectArg_{k}'],())},(i,t)
        elif t[0]=='+' and re.search(r'\+\d',e['Name_lang']) and i not in (2566,2505,2590): assert nums(t)==nums(e['Name_lang']),(i,t,e['Name_lang'])
    BIT=dict(head=1,neck=2,shoulder=3,back=16,chest=5,wrist=9,hands=10,legs=7,feet=8,shield=14,held=23); seen=set(); n=0
    for cls,specs in L.eval('NS.ENCHANT_SPECS').items():
        for spec in specs.values():
            for place in list(BIT)+['one','two','ranged']:
                good=L.eval('NS.EnchantsFor')(spec,place)
                if good is None: assert place in ('held','shield','ranged') ,(cls,spec[1],place); continue
                good=list(good.values()); assert None not in good and len({g[1] for g in good})==len(good),(cls,spec[1],place)      # no misspelt or repeated pick
                for g in good:
                    i,spell=str(g[1]),str(g[2]); assert put[spell]==i,(g[3],spell); assert L.eval('NS.ENCHANTS')[g[1]]; q=eq[spell]; c,sub,inv=[int(q['EquippedItem'+k]) for k in ('Class','Subclass','InvTypes')]
                    if place in BIT:
                        assert c==4 and (inv>>BIT[place]&1 or place=='shield' and sub>>6&1 and inv in (0,1<<14)),(g[3],place,c,sub,inv)
                    elif place=='ranged': assert c==2 and sub==262156 and cls in ('HUNTER','ROGUE','DRUID')
                    else: assert c==2 and sub>>(7 if place=='one' else 8)&1,(g[3],place,sub)                                          # one- and two-handed swords
                    if g[5]:
                        r=reag.get(spell)
                        if r is None: r=reag[next(s for item in uses[spell] for s in make.get(item,[]) if s in reag and it[item]['Display_lang']==g[3])]
                        assert g[5]==', '.join(f"{r[f'ReagentCount_{k}']} {it[r[f'Reagent_{k}']]['Display_lang']}" for k in range(8) if r[f'Reagent_{k}']!='0'),g[3]
                    assert names[spell]['Name_lang'].endswith(g[3]) or any(it[x]['Display_lang']==g[3] for x in uses.get(spell,[])),(g[3],names[spell]['Name_lang'])
                    seen.add((i,place)); n+=1
    print(f'   checked {len(seen)} enchants on their slots against game tables')
def t_enchants():
    def see(pre='',db=None):
        L=boot(db,ENCH+pre); L.execute('NS.TogglePanel("Gear","enchants") tick(1)'); check_layout(L); return L
    def rows(L): return {plain(r.slot.text):(plain(r.now.text),plain(r.best.text),'best' if visible(r.mark) else plain(r.state.text)) for r in L.globals().all.values() if r.slot and r.best and not isinstance(r.slot,str) and visible(r)}
    def btns(L): return [o.lab.text for o in L.globals().all.values() if o.tmpl=='UIPanelButtonTemplate' and visible(o) and o.lab and o.lab.text not in ('Enchants','Back to gear','Switch back','Put on PvP gear')]
    def click(L,label): o=[o for o in L.globals().all.values() if visible(o) and o.s.OnClick and o.lab and o.lab.text==label]; assert len(o)==1,(label,len(o)); o[0].s.OnClick(o[0]); check_layout(L)
    L=see('trees={{"Arms",5},{"Fury",31},{"Protection",15}} wear(1,"HEAD",1503) wear(7,"LEGS",1506) wear(9,"WRIST",927) wear(8,"FEET") wear(3,"SHOULDER",2606) wear(6,"WAIST") wear(16,"2HWEAPON",1900) wear(5,"ROBE",99999)')
    r=rows(L); assert btns(L)==['Arms','> Fury <','Protection'],btns(L); assert 'Ranged' not in r and 'Waist' not in r and len(r)==11
    assert r['Head']==('+150 health','+150 health','best') and r['Legs']==('+8 Strength','+150 health','Good') and r['Wrist']==('+7 Strength','+9 Strength','Upgrade') and r['Feet']==('None','8% run speed','Missing'),r
    assert r['Shoulder'][2]=='Good' and r['Main hand']==('Crusader','Crusader','best') and r['Off hand']==('Two-handed weapon','-','') and r['Back'][0]=='Nothing worn' and r['Chest'][0]=='Another enchant' and r['Chest'][2]=='Upgrade',r
    click(L,'Protection'); assert rows(L)['Feet'][1]=='+4 Defense, +10 Stamina' and '> Protection <' in btns(L) and L.eval('NS.db.enchantSpec["Me-Realm"]')==3
    click(L,'Fury'); assert L.eval('NS.db.enchantSpec["Me-Realm"]') is None; L.execute('trees[1][2]=41 tick(1)'); assert '> Arms <' in btns(L)                       # follows the talents again
    o=next(x for x in L.globals().all.values() if x.slot and x.best and not isinstance(x.slot,str) and x.slot.text=='Wrist'); L.globals().ROW=o; t=tip(L,'ROW'); assert '+9 Strength' in t and 'Materials: 6 Illusion Dust, 6 Greater Eternal Essence' in t and any(x.startswith('From: An enchanter') for x in t),t
    hasnt(L,'gear below'); click(L,'Back to gear'); has(L,"Click a slot to pick an item"); hasnt(L,'Best in PvP'); click(L,'Enchants'); has(L,'Best in PvP'); hasnt(L,'Click a slot')
    L=see('class="DRUID" trees={{"Balance",2},{"Feral Combat",40},{"Restoration",9}}'); assert btns(L)==['Balance','> Feral <','Restoration']
    L=see('class="DRUID" trees={{"Gleichgewicht",2},{"Wilder Kampf",1},{"Wiederherstellung",9}}'); assert btns(L)[2]=='> Restoration <'                              # another language: by place
    L=see('class="PRIEST"'); assert btns(L)==['Discipline','Holy','Shadow']; has(L,'Pick your spec'); click(L,'Shadow'); hasnt(L,'Pick your spec')                     # talents not readable
    L=see('class="HUNTER" wear(18,"RANGED",664) wear(16,"WEAPON") wear(17,"WEAPONOFFHAND",2564)'); r=rows(L); assert btns(L)==[] and r['Ranged']==('+7 ranged damage','+2% ranged crit','Good') and r['Main hand'][1]=='+15 Agility' and r['Off hand'][2]=='best',r
    L=see('class="SHAMAN" trees={{"Elemental",40},{"Enhancement",0},{"Restoration",9}} wear(16,"WEAPONMAINHAND") wear(17,"SHIELD") wear(10,"HAND")'); r=rows(L); assert r['Off hand'][1]=='+1% crit' and r['Hands'][1]=='+20 Nature damage',r
    for c in ('WARRIOR','PALADIN','HUNTER','ROGUE','PRIEST','SHAMAN','MAGE','WARLOCK','DRUID'):
        for k in (1,2,3):
            for hands in ('wear(16,"2HWEAPON",8212)','wear(16,"WEAPON") wear(17,"SHIELD",7661)','wear(16,"WEAPON") wear(17,"HOLDABLE",2505)'):
                L=see(f'class="{c}" '+' '.join(f'wear({s},"{n}",{e})' for s,n,e in ((1,'HEAD',7634),(2,'NECK',8219),(3,'SHOULDER',7882),(15,'CLOAK',2619),(5,'CHEST',8719),(9,'WRIST',2566),(10,'HAND',2617),(7,'LEGS',7629),(8,'FEET',8719)))+hands,f'EasyPvPDB={{enchantSpec={{["Me-Realm"]={k}}}}}')
                L.execute('for _,o in ipairs(all) do if o.slot and o.best and type(o.slot)=="table" and o.s.OnEnter then o.s.OnEnter(o) o.s.OnLeave(o) end end')
    L=see('function GetInventoryItemLink() return SECRET end function UnitClass() return SECRET,SECRET end'); L=boot(); L.execute('NS.TogglePanel("Gear","enchants") tick(1)'); check_layout(L)
    # the line on the Overview: only at the highest level, and only while something is missing
    step=lambda L: visible(L.eval('NS.Pages.Rank.steps.enchants'))
    L=boot(None,ENCH+'wear(8,"FEET") wear(9,"WRIST") wear(3,"SHOULDER") wear(1,"HEAD",1503)'); L.execute('NS.TogglePanel("Rank") tick(1)'); assert step(L); has(L,'None on wrist, feet'); check_layout(L)
    L.execute('wear(10,"HAND") wear(7,"LEGS") tick(1)'); has(L,'4 slots have none'); L.execute('local b=NS.Pages.Rank.steps.enchants b.s.OnEnter(b) b.s.OnClick(b)'); has(L,'Best in PvP')
    L.execute('NS.TogglePanel("Rank") level=59 tick(1)'); assert not step(L); check_layout(L); L.execute('level=60 gearlist={} tick(1)'); assert not step(L)
    L.execute('SlashCmdList.EASYPVP("enchants")'); has(L,'Best in PvP'); L.execute('SlashCmdList.EASYPVP("gear")'); has(L,'Click a slot to pick'); L.execute('SlashCmdList.EASYPVP("gear")'); assert not L.eval('EasyPvPPanel.shown')
def t_titles():
    A_='Private,Corporal,Sergeant,Master Sergeant,Sergeant Major,Knight,Knight-Lieutenant,Knight-Captain,Knight-Champion,Lieutenant Commander,Commander,Marshal,Field Marshal,Grand Marshal'; H_='Scout,Grunt,Sergeant,Senior Sergeant,First Sergeant,Stone Guard,Blood Guard,Legionnaire,Centurion,Champion,Lieutenant General,General,Warlord,High Warlord'
    for i,(side,names) in enumerate((('Horde',H_),('Alliance',A_))):
        L=boot(None,FULL+f'side="{side}" '+' '.join(f'PVP_RANK_{k+5}_{i}="{n}"' for k,n in enumerate(names.split(',')))+' prog.currentWeekProgressiveMaxLevel=12'); L.execute('NS.TogglePanel("Road to 14") tick(1)'); check_layout(L)
        for k,n in enumerate(names.split(',')): has(L,f'{k+1} | {n} | ')
        for r in range(0,14): L.execute(f'prog.renownLevel={r} prog.currentWeekProgressiveMaxLevel={r+1} tick(1)'); has(L,names.split(',')[r]+f', Rank {r+1}'); check_layout(L)
def t_rewards():
    I=load_items(); D=open(f'{A}/RewardData.lua',encoding='utf8').read()
    for i in re.findall(r'\b\d{5,6}\b',D.split('REP_REWARDS')[0].replace('71542','')): assert i in I,i
    # reputation gold prices, levels and standings against the game's table
    n=0
    for row in re.findall(r'^            \{ ([\d, ]+) \},$',D.split('REP_REWARDS')[1],re.M):
        v=[int(x) for x in row.split(',')]; assert 4<=v[0]<=7 and len(v)%3==1
        for k in range(1,len(v),3):
            x=I[str(v[k])]; assert (int(x['RequiredLevel']),int(x['BuyPrice']))==(v[k+1],v[k+2]),x['Display_lang']; assert x['MinReputation'] in('0',str(v[0])); n+=1
    print('   checked',n,'reputation items against game tables')
    # every Honor price used is one the game's price table has
    E=[r for r in csv.DictReader(open(f'{DB}/ItemExtendedCost.csv',encoding='utf8')) if r['CurrencyID_0']=='1792']
    game={(int(r['CurrencyCount_0']),r['ItemID_0'],int(r['ItemCount_0'])) for r in E}
    L=boot(); mark={'Warsong Gulch':'20558','Arathi Basin':'20559','Alterac Valley':'20560','Darkspear Islands':'274895'}; used=set()
    def views(L):
        for v in ('By rank','Blue armor','Epic armor','Epic weapons','Warsong Gulch','Arathi Basin','Darkspear Islands','Alterac Valley'):
            L.execute(f'for _,o in ipairs(all) do if o.tmpl=="UIPanelButtonTemplate" and o.lab and o.lab.text=="{v}" then o.s.OnClick(o) end end'); yield v
    L.execute('NS.TogglePanel("Rewards")')
    wheel='for _,o in ipairs(all) do if o.s.OnMouseWheel and o:IsVisible() then o.s.OnMouseWheel(o,%d) end end'
    for s in ('Alliance','Horde'):
        for c in ('WARRIOR','PALADIN','HUNTER','ROGUE','PRIEST','SHAMAN','MAGE','WARLOCK','DRUID'):
            for lv in (60,39,12):
                if lv<60 and c not in('WARRIOR','HUNTER','MAGE'): continue
                L.execute(f'side="{s}" class="{c}" level={lv}')
                for v in views(L):
                    for turn in range(3):
                        check_layout(L); L.execute('NS.Draw.Rewards()'); t=text(L); assert 'Loading' not in t and ('Rank ' in t or 'evel ' in t or 'Friendly' in t),t
                        if v in('Blue armor','Epic armor'): L.execute('for _,o in ipairs(all) do if o.lab and o.lab.text:find("^Show ") and o.shown then o.s.OnClick(o) end end')
                        else: L.execute(wheel%-4)
    for k in ('Known',): pass
    L.execute('side="Horde" class="WARRIOR" level=60 honor=8450 bag={[20558]=12,[20559]=8,[272478]=1} NS.TogglePanel("Rank") NS.TogglePanel("Rewards")')
    V=views(L); next(V); has(L,'Greater Insignia of the Horde'); has(L,'5,250'); has(L,'1g 50s'); has(L,'Brave Stonehide, Hall of Legends, Orgrimmar'); check_layout(L)
    next(V); has(L,'Premier Mortarplate Headguard'); has(L,'You have it'); has(L,'Still to buy: 51,700 Honor'); has(L,'Marks: 12/25 Warsong, 8/35 Arathi, 0/10 Darkspear, 0/15 Alterac'); has(L,'Lady Palanseer'); check_layout(L)
    L.execute('NS.db.history["Me-Realm"]={{t=server or time(),bg="Arathi Basin",res="win",rep=1,honor=865,len=900}} NS.Draw.Rewards()'); has(L,'about 50 battlegrounds at your 865 a match'); check_layout(L)
    L.execute('bag[272507]=1 NS.Draw.Rewards()'); has(L,'You have the epic'); has(L,'Still to buy: 42,700 Honor'); L.execute('bag[272507]=nil')
    next(V); has(L,'Premier Warlord\'s Mortarplate Armor'); has(L,'Rank 13, level 60'); has(L,'2,650'); has(L,'so get the blue piece first')
    next(V); has(L,'22,500'); hasnt(L,'Tome'); has(L,'Rank 14, level 60')
    next(V); has(L,"Scout's Medallion"); has(L,'Honored, level 58'); has(L,'other levels too'); hasnt(L,'Loading')
    L.execute('level=30 NS.Draw.Rewards()'); has(L,'Honored, level 28'); L.execute('level=60')
    # an item the game has not loaded yet, and secret values
    L.execute('items[21567].loaded=false NS.Draw.Rewards()'); has(L,'Loading...'); assert L.eval('asked[21567]'); L.execute('items[21567].loaded=nil NS.Draw.Rewards()'); hasnt(L,'Loading...')
    # opening a vendor corrects prices, for this character
    L.execute('vendor={{id=272480,cost={{8000,"|Hcurrency:1792|h"},{12,"|Hitem:20560::|h"}}},{id=272478,cost={{7500,"|Hcurrency:1792|h"},{10,"|Hitem:20558::|h"}}},{id=19534,money=67500},{id=5,money=1},{id=272481,cost={{5,"|Hitem:999|h"}}}} fire("MERCHANT_SHOW")')
    assert L.eval('(function() local n=0 for _ in pairs(NS.db.prices["Me-Realm"]) do n=n+1 end return n end)()')==2
    L.execute('NS.Draw.Rewards()'); has(L,'6g 75s'); V=views(L); next(V); next(V); has(L,'8,000'); has(L,'0/12 Alterac')
    L.execute('vendor={{id=272480,cost={{9000,"|Hcurrency:1792|h"},{15,"|Hitem:20560::|h"}}}} fire("MERCHANT_SHOW") NS.Draw.Rewards()'); has(L,'0/15 Alterac')
    mapit='for _,o in ipairs(all) do if o.lab and o.lab.text=="Mark on map" then o.s.OnClick(o) end end'
    L.execute(mapit); has(L,'Lady Palanseer, Hall of Legends, Orgrimmar (40.6, 68.5)','said'); L.execute('waypoints=true '+mapit); assert L.eval('waypoint[1]')==1454
    L.execute('for _,o in ipairs(all) do if o.item and o.s.OnEnter then o.s.OnEnter(o) o.s.OnLeave(o) o.s.OnMouseUp(o) end end')
    L.execute('GetMoney=function() return SECRET end C_Item.GetItemCount=function() return SECRET end UnitLevel=function() return SECRET end NS.Draw.Rewards()')
    L.execute('class="MONK" NS.Draw.Rewards()'); L.execute('side=nil for _=1,2 do NS.Draw.Rewards() end')
    src=open(f'{A}/Rewards.lua',encoding='utf8').read(); bg=dict(WSG='Warsong Gulch',AB='Arathi Basin',DI='Darkspear Islands',AV='Alterac Valley')
    for h,m,b,seal,rk,sh in re.findall(r'= \{ (\d+), +(\d+), (\w+), +(\d+), (\d+), +(\d+) \}',src): used|={(int(h),mark[bg[b]],int(m)),(int(sh),'0',0)}
    for h,m,b in re.findall(r'honor = (\d+), marks = (\d+), bg = (\w+)',src): used.add((int(h),mark[bg[b]],int(m)))
    for h in re.findall(r'\{ honor = (\d+)(?: \}|, money)',src): used.add((int(h),'0',0))
    assert used==game,(used-game,game-used); print('   checked',len(used),'Honor prices: the same set as the game\'s price table')
def t_icons():
    L=boot(); L.execute(AB+' pois[1609]=nil pois[1612]=37 tick(1)')
    q='(function() local o={} for _,t in ipairs(all) do local v,p=t.shown,t.parent while p do v=v and p.shown p=p.parent end if v and t.tex=="Interface\\\\Minimap\\\\POIIcons" then o[#o+1]=math.floor(t.tc[1]*256/18+.5)+14*math.floor(t.tc[3]*512/18+.5) end end table.sort(o) return table.concat(o," ") end)()'
    assert L.eval(q)=='16 25 28 35 37 37',L.eval(q)      # every base's own map icon, and the assaulted one again on its timer
    L.execute('SlashCmdList.EASYPVP("") for _,p in ipairs{"Weekly","Reputation","History","Settings"} do NS.TogglePanel(p) end side="Alliance" tick(2)'); side=L.eval('atlases'); assert side['UI-Character-Info-Honor-Icon-Alliance'] and side['UI-Character-Info-Honor-Bar-BG-Alliance']
    L.execute('side=nil NS.TogglePanel("Reputation") tick(2)')
    # every texture and atlas used exists in this build
    files={(r['FilePath']+r['FileName']).lower().rsplit('.',1)[0] for r in csv.DictReader(open(f'{DB}/ManifestInterfaceData.csv',encoding='utf8'))}
    names={r['Name'].lower() for r in csv.DictReader(open(f'{DB}/UiTextureAtlasElement.csv',encoding='utf8'))}
    for t in L.eval('textures').keys(): assert 'AddOns' in t or t.lower() in files,t
    for t in L.eval('atlases').keys(): assert t.lower() in names,t
def t_upgrade():
    L=boot('EasyPvPDB={repsInBG=false,framePos={"TOPRIGHT","TOPRIGHT",-263,-90},minimap={show=true,angle=200},records={["Me-Realm"]={w=3,l=4}}}'); L.execute('NS.TogglePanel() tick(1)'); has(L,'3 - 4')
    L.execute('SlashCmdList.EASYPVP("test") tick(1)'); assert L.eval('EasyPvPStatus.pts[1][1]')=='TOPRIGHT'
def t_win_math():
    L=boot(); L.execute("AB,DI=NS.BGS[529].race,NS.BGS[2997].race function pf(r,a,h,ba,bh,pend) local w,t,s=NS.PlayForward(r,{Alliance=a,Horde=h},{Alliance=ba,Horde=bh},pend or {},2000) return w,t,s and s.Alliance,s and s.Horde end")
    pf=lambda x: L.eval(f'pf({x})')
    w,t,a,h=pf('AB,1000,1000,3,2'); assert (w,round(t),a,h)==('Alliance',600,2000,1666),(w,t,a,h)      # 1000/(10/6)=600s
    w,t,a,h=pf('AB,1500,1000,1,4'); assert (w,round(t),h,a)==('Horde',300,2000,1750)                      # behind but 4 bases
    assert pf('AB,1000,1000,2,2')[0]=='tie'; assert pf('AB,0,0,0,0')[0] is None
    w,t,a,h=pf('AB,0,1900,0,0,{{t=30,owner="Alliance"}}'); assert w=='Alliance' and round(t)==30+2400
    # brute-force check: simulate in 10 ms steps, random states
    import random; random.seed(4)
    R={'AB':[0,10/12,10/9,10/6,10/3,30],'DI':[0,1,1.5,2,25]}
    for _ in range(60):
        k=random.choice(['AB','DI']); n=len(R[k])-1; ba=random.randint(0,n-1); bh=random.randint(0,n-1-ba)
        a,h=random.randint(1500,1990),random.randint(1500,1990); own=random.choice(['Alliance','Horde']); tp=random.uniform(0,60)
        w,t,_,_=pf(f'{k},{a},{h},{ba},{bh},{{{{t={tp},owner="{own}"}}}}')
        x,y,c,A,H=float(a),float(h),0.0,ba,bh; done=False
        while x<2000 and y<2000:
            if not done and c>=tp: done=True; A+=own=='Alliance'; H+=own=='Horde'
            x+=R[k][A]*.01; y+=R[k][H]*.01; c+=.01
        assert abs(c-t)<.1,(k,a,h,ba,bh,own,tp,w,t,c)
        if x>=2000 and y<1999: assert w=='Alliance'
        if y>=2000 and x<1999: assert w=='Horde'
def t_win_box():
    L=boot(); L.execute('wid[7467]={leftBarValue=1000,rightBarValue=1000,leftBarMax=2000} world={inside=true,id=529} pois={[1610]=38,[1615]=28,[1620]=23,[1626]=20,[1631]=35} fire("PLAYER_ENTERING_WORLD",false,false) tick(1)')
    has(L,'Alliance wins in 9:5'); has(L,'2000  -  1666'); has(L,'Hold 3 bases to win | take 1 more')   # Horde player
    L.execute('tick(4)'); has(L,'Alliance wins in 9:5')                                               # counts down between score steps
    L.execute('pois[1620]=nil pois[1623]=24 tick(1)'); has(L,'Horde wins in')                         # Horde capture in progress is counted
    L.execute('pois[1623]=nil pois[1621]=25 tick(1)'); has(L,'Hold 3 bases to win | you have enough')
    L.execute('wid[7467].leftBarValue=1990 tick(1)'); has(L,'Hold 5 bases to win | take 2 more')
    L.execute('GetBattlefieldArenaFaction=function() return 1 end tick(1)'); has(L,'Hold 1 base to win | you have enough')
    L.execute('NS.db.predict=false tick(1)'); hasnt(L,'to win')
    L.execute('NS.db.predict=true wid[7467].leftBarValue=SECRET tick(1)'); hasnt(L,'to win')
    L.execute('wid[7467].leftBarValue=1500 tick(1)'); has(L,'to win'); L.execute('fire("PVP_MATCH_COMPLETE",1) tick(1)'); hasnt(L,'to win')
    L=boot(); L.execute('world={inside=true,id=489} fire("PLAYER_ENTERING_WORLD",false,false) tick(1)'); hasnt(L,'to win')
def t_tables():
    L=boot(); poi={r['ID']:r for r in csv.DictReader(open(f'{DB}/AreaPOI.csv',encoding='utf8'))}
    st=list(csv.DictReader(open(f'{DB}/AreaPOIState.csv',encoding='utf8'))); n=0; mine=set()
    chk=L.eval('function(i) local x=NS.ICONS[i]; if x then return x.state,x.owner or "" end return "none","" end')
    def ok(icon,desc,who):
        s,o=chk(int(icon)); want={'Alliance Controlled':('held','Alliance'),'Horde Controlled':('held','Horde'),'Destroyed':('destroyed','')}.get(desc)
        if desc in('In Conflict','Contested'): assert s=='contested' and o,who
        elif want: assert (s,o)==want,(who,s,o)
        else: assert s in('neutral','flag'),(who,desc,s)
    for bg in (529,30,2997):
        for i,p in L.eval(f'NS.BGS[{bg}].points').items():
            for j in range(3,len(p)+1):
                r=poi[str(p[j])]; mine.add(r['ID']); assert r['Name_lang']==p[1] and r['ContinentID']==str(bg),(p[1],r); ok(r['Icon'],r['Description_lang'],p[1]); n+=1
    for s in st:
        if s['AreaPoiID'] in mine and s['Description_lang']: ok(s['IconEnumValue'],s['Description_lang'],s['AreaPoiID']); n+=1
    miss=[r['Name_lang'] for r in poi.values() if r['ContinentID'] in('529','30','2997') and r['Icon']!='6' and r['ID'] not in mine]; assert not miss,miss
    print('   checked',n,'objective states against game tables')
# --part=rewards, --part=rest and --part=shots can run side by side; without it, everything runs
PART=next((a[7:] for a in sys.argv if a.startswith('--part=')),'all')
bad=0
for k,f in list(globals().items()):
    if k.startswith('t_') and (PART=='all' or PART!='shots' and {'t_rewards':'rewards','t_enchants':'enchants','t_enchantdata':'enchants'}.get(k,'rest')==PART):
        try: f(); print('PASS',k)
        except Exception as e: bad+=1; import traceback; print('FAIL',k,str(e)[:900],traceback.extract_tb(e.__traceback__)[1])
if PART=='store': exec(open('tests/store.py',encoding='utf8').read())
if ('--shots' in sys.argv or PART=='shots') and not bad: exec(open('tests/shots.py',encoding='utf8').read())
sys.exit(bad>0)
