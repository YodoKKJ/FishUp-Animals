import random, math, statistics, sys
POWER_XP = [0,272,3090,7326,24728,58614,214768,498832,1333192,3410474,8084086,14025704,27726220,47655158,76255246,128774430,201136814,296522398,402031780,526826356]

# ---- species: bait only ----
SPECIES = [(0.79,0.0),(0.10,0.4),(0.01,0.7),(0.001,1.0)]  # per TIER total base chance, bait exponent
# split: commons 4 share .79 ; uncommons 2 share .2 -> handled as tier totals
TIER_BASE=[0.789,0.20,0.01,0.001]; TIER_EXP=[0,0.4,0.7,1.0]
TIER_INC=[1,4,25,200]
# ---- sizes / mutations: dice luck ----
SIZE_W=[40,35,18,6,1]; SIZE_M=[0.75,1,1.5,2,3]; P_SIZE=0.28
MUTS=[(40,1.5),(100,2),(100,2),(250,2.5),(500,3),(1000,3.5),(2500,4),(6000,5)]; P_MUT=0.29
def mut_pow(i): return 0.13+0.20*i/7
FACE={"W":[1,1,1,1,1,1],"Y":[.45,.45,1,1,1.05,1.05],"G":[.3,.3,.6,.8,2.2,2.2],"D":[.15,.15,.4,.7,2.6,3.0],"C":[.05,.1,.25,.6,2.5,4.5]}
ORDER="WYGDC"
def ladder():
    sets=[["W"]]; cur=["W"]
    total_ops=6+7*4
    for step in range(1,total_ops+1):
        want=1+math.ceil(6*step/total_ops*1.15)  # dice count a bit ahead of upgrades
        want=min(7,want)
        if len(cur)<want: cur=cur+["W"]
        else:
            lo=min(range(len(cur)),key=lambda i:ORDER.index(cur[i]))
            if ORDER.index(cur[lo])==4:
                cur=cur+["W"]
            else:
                cur=cur.copy(); cur[lo]=ORDER[ORDER.index(cur[lo])+1]
        cur=sorted(cur,key=lambda d:-ORDER.index(d)); sets.append(cur)
    return sets
LAD=ladder()
COIN_SET=[0,2,4,6]+list(range(7,34))   # 31 coin rods -> ladder index (Leviathan = 33)
assert len(COIN_SET)==31

def wpick(ws,rng):
    t=sum(ws); r=rng.random()*t
    for i,w in enumerate(ws):
        r-=w
        if r<=0: return i
    return len(ws)-1
def roll(st,rng):
    l=1
    for d in st: l*=wpick(FACE[d],rng)+1
    return l

def catch(zone,rod,bait,rng,P):
    ws=[TIER_BASE[t]*bait**TIER_EXP[t] for t in range(4)]
    tier=wpick(ws,rng)
    luck=roll(LAD[COIN_SET[rod]],rng)*1.1
    sw=[SIZE_W[k]*luck**(P_SIZE*k/4) for k in range(5)]
    s=wpick(sw,rng)
    mult=1; epic=tier==3
    for i in range(len(MUTS)-1,-1,-1):
        ch,m=MUTS[i]
        if rng.random()<min(1,luck**mut_pow(i)/ch): mult=m; epic=True; break
    return P.get('base',1)*TIER_INC[tier]*SIZE_M[s]*P['zinc']**zone*mult, epic

def build(P):
    def award(i):  # i = level-1; optional two-part curve: a0 -> A20 (levels 1-20), A20 -> A30 (21-30)
        if 'A20' in P:
            if i <= 19: return P['a0']*(P['A20']/P['a0'])**(i/19)
            return P['A20']*(P['A30']/P['A20'])**((i-19)/10)
        return P['a0']*P['ag']**i
    pond=[(0 if i==0 else P['pp0']*P['pg']**(i-1), award(i)) for i in range(30)]
    pen=[P['pe0']*P['peg']**i for i in range(11)]
    rods=[0]+[P['r0']*P['rg']**i for i in range(30)]
    baits=[(P['b0']*P['bg']**i, 1.25*(10/1.25)**(i/14)) for i in range(15)]
    return pond,pen,rods,baits

def sim(P,seed=1,verbose=False,horizon=30*3600,want_state=False):
    pond_t,pen_t,rod_t,bait_t=build(P)
    rng=random.Random(seed)
    t=0;money=0;xp=0;pond=0;pen=0;rod=0;bait=-1;pets=[];zone=0;reached={0:0};here=0;state={}
    while t<horizon and zone<19:
        cap=12+3*pen
        bought=True
        while bought:
            bought=False
            opts=[]
            if pond+1<30: opts.append((pond_t[pond+1][0],'pond'))
            if pen<11: opts.append((pen_t[pen],'pen'))
            if rod+1<31: opts.append((rod_t[rod+1],'rod'))
            if bait+1<15: opts.append((bait_t[bait+1][0],'bait'))
            opts.sort()
            for price,k in opts:
                if price<=money:
                    money-=price;bought=True
                    if k=='pond':pond+=1
                    elif k=='pen':pen+=1
                    elif k=='rod':rod+=1
                    else:bait+=1
                    break
        income=sum(pets[:cap])
        if here<10:
            inc,epic=catch(zone,rod,bait_t[bait][1] if bait>=0 else 1,rng,P)
            pets.append(inc);pets=sorted(pets,reverse=True)[:cap]
            dt=22+(10 if epic else 0);here+=1
        else:
            dt=10;xp+=pond_t[pond][1]*2*dt*P.get('tm',1)
        money+=income*dt;t+=dt
        while zone<19 and xp>=POWER_XP[zone+1]:
            zone+=1;here=0;reached[zone]=t;state[zone]=(pond,pen,rod,bait)
            if verbose:print(f"zone {zone+1:2d} {t/60:6.1f}min pond L{pond+1} pen {cap} rod#{rod+1} bait#{bait+1} inc/s {income:.3g} money {money:.3g}")
    if want_state: return reached,state
    return reached
def report(P,n=8):
    res=[sim(P,s) for s in range(n)]
    out=[]
    for z in range(20):
        v=[x[z]/60 for x in res if z in x]
        out.append(statistics.median(v) if len(v)==n else None)
    return out
P=dict(a0=2,ag=1.41,pp0=1500,pg=2.9,pe0=8e3,peg=7.5,r0=250,rg=2.45,b0=400,bg=5.5,zinc=2.4)
if __name__=="__main__":
    for i,s in enumerate(LAD): print(i,"".join(s))
