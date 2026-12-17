import json,random,os
from multiprocessing import Pool
from sim import play,valid_place
from solve import robustness
lv=json.load(open('levels_raw.json')); sol=json.load(open('sol.json'))
extra={14:[[149,535,1],[74,277,-1]],24:[[101,45,1],[164,385,1],[109,252,-1]]}
def improve(l):
    rng=random.Random(l['id'])
    cands=[]
    b=sol[str(l['id'])]['best']
    if b: cands.append(b['wells'])
    if l['id'] in extra: cands.append(extra[l['id']])
    best=None
    for w in cands:
        w=[[round(x),round(y),s] for x,y,s in w]
        if not valid_place(l,w): continue
        st=play(l,w); r=robustness(l,w,st) if st else 0
        if best is None or (st,r)>best[:2]: best=(st,r,w)
    st,r,w=best
    for _ in range(2500 if r<0.75 else 300):
        w2=[[round(x+rng.gauss(0,6)),round(y+rng.gauss(0,6)),s] for x,y,s in w]
        if not valid_place(l,w2): continue
        s2=play(l,w2)
        if s2<st: continue
        r2=robustness(l,w2,s2)
        if (s2,r2)>(st,r): st,r,w=s2,r2,w2
    return l['id'],st,r,w
with Pool(4) as p: res=p.map(improve,lv)
for (i,st,r,w),l in zip(res,lv):
    print(i,st,round(r,2),w)
    l['hint']=w
os.makedirs('../Pullstar/Resources',exist_ok=True)
json.dump(lv,open('../Pullstar/Resources/levels.json','w'),separators=(',',':'))
