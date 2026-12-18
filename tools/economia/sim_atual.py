"""Rough player simulation of Fish for Animals economy (current config)."""
import random, math, sys

# ---------- data copied from the game ----------
POWER_XP = [0,272,3090,7326,24728,58614,214768,498832,1333192,3410474,8084086,14025704,27726220,47655158,76255246,128774430,201136814,296522398,402031780,526826356]
RARITY_W = [60,27,10,3]; COUNT = [4,2,1,1]
SIZES_W = [30,34,24,9,2.5,0.5]; SIZE_INC=[1,2,5,15,60,300]; TIER_INC=[1,4,25,200]; ZONE_INC=2.4
MUT = [(75,2),(225,3),(450,4),(450,4),(900,5),(1500,6),(3000,8),(7500,12)]  # (chance, mult)
MUT_POW=0.55; SIZE_POW=0.6; TIER_LUCK=1.15; MIN_SIZE=2
POND = [(0,2),(2e3,3.7),(8e3,6.8),(32e3,12.7),(130e3,23.4),(510e3,43.3),(2e6,80),(8.2e6,148),(33e6,274),(130e6,508),(520e6,939),(2.1e9,1740),(8.4e9,3210),(34e9,5950),(64e9,6420),(120e9,6940),(230e9,7490),(440e9,8090),(830e9,8740),(1.6e12,9440),(3e12,10200),(5.7e12,11000),(11e12,11900),(21e12,12800),(39e12,13900),(74e12,15000),(140e12,16200),(270e12,17500),(510e12,18900),(970e12,20400)]
PEN_PRICES=[20e3,300e3,3e6,25e6,200e6,1.5e9,12e9,100e9,800e9,6e12,40e12]
RODS=[0,300,1000,2500,7000,2e4,5e4,1.3e5,3.5e5,9e5,2.5e6,6e6,1.6e7,4e7,1e8,2.75e8,7e8,1.8e9,5e9,1.3e10,3.5e10,9e10,2.5e11,6.5e11,1.7e12,4.5e12,1.2e13,3e13,8e13,2e14,5e14]
SETS=[["W"],["W","W"],["G","W"],["G","G"],["G","G","W"],["R","G","W"],["R","G","G"],["R","R","G"],["R","R","G","W"],["R","R","G","G"],["R","R","R","G"],["R","R","R","R"]]
FACE={"W":[1,1,1,1,1,1],"G":[.45,.45,1,1,1.05,1.05],"R":[.3,.3,.6,.8,2.2,2.2]}
BAITS=[(500,1.1),(2500,1.15),(2e4,1.2),(1.5e5,1.25),(1e6,1.3),(6e6,1.4),(3.5e7,1.5),(2e8,1.6),(1e9,1.7),(6e9,1.8),(3.5e10,1.9),(2e11,2),(1.2e12,2.15),(8e12,2.3),(5e13,2.5)]
NRANKS=34  # rods ranked by strength incl. robux ones; coin rods take ranks with Diamond/VIP inserted around 25-26
def rod_rank(i):  # coin rod index (0-based) -> rank among 34
    r=i+1
    if i>=25: r+=2  # Diamond, VIP sit between Magma and Thunder
    return r
def dice_set(rank):
    step=1+math.floor((rank-1)*(len(SETS)-1)/(NRANKS-1)+0.5)
    return SETS[min(len(SETS),step)-1]

CATCH_SECONDS=22; EPIC_EXTRA=10

def wpick(ws,rng):
    t=sum(ws); r=rng.random()*t
    for i,w in enumerate(ws):
        r-=w
        if r<=0: return i
    return len(ws)-1

def roll_dice(st,rng):
    l=1
    for d in st: l*=wpick(FACE[d],rng)+1
    return l

def catch(zone,rod_i,bait_luck,rng):
    luck=roll_dice(dice_set(rod_rank(rod_i)),rng)*bait_luck*1.1
    ws=[RARITY_W[t]*COUNT[t]*luck**(TIER_LUCK*t/3) for t in range(4)]
    tier=wpick(ws,rng)
    sz=list(range(MIN_SIZE-1,6)); n=len(sz)
    sw=[SIZES_W[s]*max(0.5,luck)**(SIZE_POW*k/(n-1)) for k,s in enumerate(sz)]
    size=sz[wpick(sw,rng)]
    boost=max(0.5,luck)**MUT_POW; mult=1; epic=tier==3
    for ch,m in reversed(MUT):
        if rng.random()<min(1,boost/ch): mult=m; epic=True; break
    inc=SIZE_INC[size]*TIER_INC[tier]*ZONE_INC**zone*mult
    return inc,epic,tier,size,mult

def sim(seed=1, verbose=False, horizon=40*3600):
    rng=random.Random(seed)
    t=0; money=0; xp=0; pond=0; pen=0; rod=0; bait=-1
    pets=[]; zone=0; reached={0:0}; caught_here=0
    while t<horizon and zone<19:
        cap=3+pen
        # buy stuff (cheapest useful first)
        bought=True
        while bought:
            bought=False
            opts=[]
            if pond+1<len(POND): opts.append((POND[pond+1][0],'pond'))
            if pen<len(PEN_PRICES): opts.append((PEN_PRICES[pen],'pen'))
            if rod+1<len(RODS): opts.append((RODS[rod+1],'rod'))
            if bait+1<len(BAITS): opts.append((BAITS[bait+1][0],'bait'))
            opts.sort()
            for price,k in opts:
                if price<=money:
                    money-=price; bought=True
                    if k=='pond': pond+=1
                    elif k=='pen': pen+=1
                    elif k=='rod': rod+=1
                    else: bait+=1
                    break
        income=sum(sorted(pets,reverse=True)[:cap])
        # decide: fish while the pen is not yet full of this zone's catches
        if caught_here < cap*3:
            inc,epic,*_=catch(zone,rod,BAITS[bait][1] if bait>=0 else 1,rng)
            pets.append(inc); pets=sorted(pets,reverse=True)[:cap]
            dt=CATCH_SECONDS+(EPIC_EXTRA if epic else 0)
            caught_here+=1
        else:
            dt=10
            xp+=POND[pond][1]*2*dt
        money+=income*dt; t+=dt
        while zone<19 and xp>=POWER_XP[zone+1]:
            zone+=1; caught_here=0; reached[zone]=t
            if verbose: print(f"zone {zone+1:2d} at {t/60:7.1f} min  pond L{pond+1} pen {3+pen} rod#{rod+1} bait#{bait+1} money {money:.3g} inc/s {income:.3g}")
    return reached
if __name__=="__main__":
    r=sim(1,True)
    import statistics
    res=[sim(s) for s in range(8)]
    print("median minutes to each zone:")
    for z in range(20):
        v=[x[z]/60 for x in res if z in x]
        print(z+1, f"{statistics.median(v):.0f}" if len(v)==len(res) else f"not reached by {len(res)-len(v)} of {len(res)} in 40h")
