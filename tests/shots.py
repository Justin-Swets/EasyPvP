# Pictures of every page with made-up numbers, drawn from the addon's real layout (python tests/test_easypvp.py ... --shots)
import os
os.makedirs('preview',exist_ok=True)
now=1797960000
L=boot(None,f'server={now} reps[2798]={{name="Darkspear Trolls",reaction=4,currentReactionThreshold=0,nextReactionThreshold=3000,currentStanding=1200}} reps[510]={{name="The Defilers",reaction=6,currentReactionThreshold=9000,nextReactionThreshold=21000,currentStanding=14350}} honor=8450 FACTION_STANDING_LABEL4="Neutral"')
import random; random.seed(3); ms=[]
for i in range(26):
    bg=random.choice(['Arathi Basin','Arathi Basin','Warsong Gulch','Darkspear Islands','Alterac Valley']); w=random.random()<.5
    ms.append((now-int((26-i)*22000+random.random()*9000),bg,'win' if w else 'loss',0 if bg=='Alterac Valley' else 150 if w else 35,random.randint(120,420),random.randint(300,1150),random.randint(2,24),random.randint(560,1500)))
L.execute('NS.db.history["Me-Realm"]={'+','.join(f'{{t={t},bg="{b}",res="{r}",rank={k},rep={p},honor={h},kills={q},len={l}}}' for t,b,r,k,p,h,q,l in ms)+'} NS.db.records["Me-Realm"]={w=9,l=11}')
L.execute(MARKITEMS+'bag={[20558]=12,[20559]=30,[274895]=3} banked={[20558]=5} NS.TogglePanel("Rank") prog.renownReputationEarned=420 tick(2)'); check_layout(L); render(L,['EasyPvPPanel'],'preview/1-rank.png')
for i,p in enumerate(['Reputation','History','Settings'],2): L.execute(f'NS.TogglePanel("{p}") tick(1)'); check_layout(L); render(L,['EasyPvPPanel'],f'preview/{i}-{p.lower()}.png')
L=boot(None,'prog.weekNumber=7 qdone={true,true,true} qlog[4]={2,3}'); L.execute('NS.TogglePanel("Weekly") tick(1)'); check_layout(L); render(L,['EasyPvPPanel'],'preview/weekly.png')
N='Private,Corporal,Sergeant,Master Sergeant,Sergeant Major,Knight,Knight-Lieutenant,Knight-Captain,Knight-Champion,Lieutenant Commander,Commander,Marshal,Field Marshal,Grand Marshal'.split(',')
L=boot(None,FULL+'side="Alliance" '+' '.join(f'PVP_RANK_{k+5}_1="{n}"' for k,n in enumerate(N))+' server=1798128000 C_DateAndTime.GetSecondsUntilWeeklyReset=function() return 432000 end prog.renownLevel=8 prog.renownReputationEarned=640 prog.renownLevelThreshold=1950 prog.currentWeekProgressiveMaxLevel=12 prog.weekNumber=7 for i=1,6 do qdone[i]=true end'); L.execute('NS.TogglePanel("Road to 14") tick(1)'); check_layout(L); render(L,['EasyPvPPanel'],'preview/road.png')
L=boot(None,SIM); L.execute('local function p(s,i) NS.db.gear["Me-Realm"].picks[s]={guid="Item-"..i,link=link(i)} end NS.TogglePanel("Gear") p(1,2) p(5,10) p(15,14) p(13,9) p(16,7) p(11,4) NS.SwapGear() tick(5)'); check_layout(L); render(L,['EasyPvPPanel'],'preview/gear.png')
L=boot(); L.execute('leader=true wid[7467]={leftBarValue=900,rightBarValue=760,leftBarMax=2000} '+AB+' pois={[1610]=38,[1616]=30,[1620]=23,[1626]=20,[1631]=35} tick(1) pois[1610]=nil pois[1613]=39 tick(14) pois[1620]=nil pois[1623]=24 pois[1626]=nil pois[1627]=17 tick(9)'); check_layout(L); render(L,['EasyPvPStatus','EasyPvPInfo'],'preview/5-arathi.png')
L=boot(); L.execute('wid[1891]={state=1,text="1/3"} wid[1892]={state=2,text="0/3"} world={inside=true,id=489} fire("PLAYER_ENTERING_WORLD",false,false) tick(1)'); render(L,['EasyPvPStatus','EasyPvPInfo'],'preview/6-warsong.png')
L=boot(); L.execute('world={inside=true,id=30} pois={[1250]=11,[1349]=13,[1254]=10} fire("PLAYER_ENTERING_WORLD",false,false) tick(1) pois[1250]=nil pois[1354]=12 tick(80) pois[1349]=nil pois[1374]=4 tick(40)'); render(L,['EasyPvPStatus','EasyPvPInfo'],'preview/7-alterac.png')
L=boot(None,'honor=14450 money=412300 bag={[20558]=12,[20559]=22,[274895]=4,[272478]=1,[272449]=1,[274444]=1} prog.renownLevel=8 prog.weekNumber=7 reps[889]={name="Warsong Outriders",reaction=6,currentReactionThreshold=9000,nextReactionThreshold=21000,currentStanding=12000}')
L.execute('NS.db.history["Me-Realm"]={'+','.join(f'{{t={int(L.eval("time()"))-i*9000},bg="Arathi Basin",res="win",rep=100,honor=758,len=900}}' for i in range(8))+'} NS.TogglePanel("Rewards")')
for n,v in enumerate(('By rank','Blue armor','Epic armor','Epic weapons','Warsong Gulch','Alterac Valley')):
    L.execute(f'for _,o in ipairs(all) do if o.tmpl=="UIPanelButtonTemplate" and o.lab and o.lab.text=="{v}" then o.s.OnClick(o) end end'); check_layout(L); render(L,['EasyPvPPanel'],f'preview/rewards-{n+1}.png')
ims=[Image.open(f'preview/rewards-{n}.png') for n in range(1,7)]; o=Image.new('RGB',(ims[0].width*2,ims[0].height*3))
for k,i in enumerate(ims): o.paste(i,(k%2*i.width,k//2*i.height))
o.save('preview/rewards.png')
L=boot(None,MARKITEMS+'prog.renownLevel=9 prog.weekNumber=7 qdone={true,true,true} qlog[4]={2,3} honor=7800 bag={[20558]=12,[20559]=4,[274895]=30}')
L.execute("""local n=0 C_Item.GetItemStats=function(l) n=n+1 return {ITEM_MOD_STAMINA_SHORT=10+(tonumber(tostring(l):match("%d%d%d%d%d+")) or 0)%9,RESISTANCE0_NAME=100} end NS.TogglePanel("Rewards","next") tick(2)"""); check_layout(L); render(L,['EasyPvPPanel'],'preview/upgrade.png')
L.execute('NS.TogglePanel("Rank") tick(1)'); check_layout(L); render(L,['EasyPvPPanel'],'preview/overview-steps.png')
for n in range(1,7): os.remove(f'preview/rewards-{n}.png')
print('pictures saved in preview/')
