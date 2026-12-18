import sys, os, math, random, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sim_nova import *
# minutes to each zone for a perfect player who takes about half the bubbles (tm=1.35); a casual player
# takes ~1.75x as long: zone 20 in ~6.5 h
TARGET=[round(x*1.1,1) for x in [0,1.5,4,7,11,15,20,26,33,41,50,60,72,85,100,117,136,157,180,205]]
def err(P,n=3):
    runs=[sim(P,s,horizon=8*3600,want_state=True) for s in range(n)]
    res=[r for r,_ in runs]
    e=0
    # upgrades spread over the whole game: expected level of each at zone z (0-based upgrades bought)
    for r,st in runs:
        for z,(pond,pen,rod,bait) in st.items():
            f=z/19
            e+=0.15*((pond-29*f**0.9)/6)**2+0.15*((rod-30*f**0.9)/6)**2+0.1*((pen-11*f)/3)**2+0.1*((bait-14*f)/3)**2
    for z in range(1,20):
        v=[x[z]/60 for x in res if z in x]
        got=sum(v)/len(v) if len(v)==n else 8*60*2
        e+=math.log(got/TARGET[z])**2
    return e
P=json.load(open("bestP.json"))
P['ag']=(P['A30']/P['a0'])**(1/29)
t0=time.time(); best=err(P); print("start",best, time.time()-t0)
P['tm']=1.35
keys=[k for k in P if k not in ('ag','tm')]; rng=random.Random(7)
step={k:0.25 for k in keys}
for it in range(int(sys.argv[1]) if len(sys.argv)>1 else 150):
    k=rng.choice(keys); f=math.exp(rng.choice([-1,1])*step[k]*(0.3 if k in('ag','pg','peg','rg','bg','zinc') else 1))
    Q=dict(P); Q[k]=P[k]*f
    if k in('pg','peg','rg','bg'): Q[k]=max(1.3,Q[k])
    Q['zinc']=min(3,max(2,Q['zinc'])); Q['A30']=min(1e5,max(2e4,Q['A30'])); Q['a0']=min(6,max(1,Q['a0']))
    Q['A20']=min(6e4,max(2e3,Q.get('A20',2e4))); Q['A30']=max(Q['A30'],Q['A20']*1.2)
    Q['ag']=(Q['A30']/Q['a0'])**(1/29)
    e=err(Q)
    if e<best: best,P=e,Q
print(best); print(json.dumps(P))
json.dump(P,open("bestP.json","w"))
