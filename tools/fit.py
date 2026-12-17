"""Place sparks along the path of the most robust winning solution."""
import json,sys,random,math
from multiprocessing import Pool
from sim import Sim,play,valid_place,WON
from solve import rand_wells
from opt import optimize

def winrob(l,w):
    ok=0
    for dx in (-5,0,5):
        for dy in (-5,0,5):
            if dx or dy:
                s=Sim(l,[[x+dx,y+dy,t] for x,y,t in w]); 
                if s.run()==WON: ok+=1
    return ok/8

def fit(l):
    l=dict(l); l['sparks']=[]
    rng=random.Random(l['id'])
    wins=[]
    for _ in range(8000):
        w=rand_wells(l,rng)
        if valid_place(l,w) and Sim(l,w).run()==WON: wins.append(w)
    if len(wins)<5: wins+=optimize(l,15,300,l['id'])
    if not wins: return l['id'],None
    rng.shuffle(wins)
    scored=sorted(((winrob(l,w),w) for w in wins[:60]),key=lambda t:-t[0])
    r,w=scored[0]
    s=Sim(l,w);tr=[];s.run(tr)
    # cumulative length
    cum=[0]
    for i in range(1,len(tr)): cum.append(cum[-1]+math.dist(tr[i],tr[i-1]))
    T=cum[-1]; pts=[]
    for f in (0.38,0.72):
        i=min(range(len(tr)),key=lambda k:abs(cum[k]-f*T))
        pts.append([round(tr[i][0]),round(tr[i][1])])
    return l['id'],{"robust":r,"wells":[[round(x),round(y),t] for x,y,t in w],"sparks":pts}

if __name__=="__main__":
    lv=json.load(open('levels_raw.json'))
    ids=[int(a) for a in sys.argv[1:]]
    with Pool(4) as p: res=p.map(fit,[lv[i-1] for i in ids])
    try: ov=json.load(open('spark_overrides.json'))
    except Exception: ov={}
    for i,r in res:
        print(i,r)
        if r: ov[str(i)]=r['sparks']
    json.dump(ov,open('spark_overrides.json','w'),indent=1)
