import random,math
from sim import Sim,valid_place,WON
from solve import rand_wells
def mind(l,w):
    s=Sim(l,w);best=1e9
    while s.state==0:
        s.step();d=math.hypot(s.px-s.gx,s.py-s.gy);best=min(best,d)
    return (0 if s.state==WON else best), s.stars()
def optimize(l,restarts=30,iters=300,seed=0):
    rng=random.Random(seed);found=[]
    for r in range(restarts):
        w=rand_wells(l,rng)
        while not valid_place(l,w): w=rand_wells(l,rng)
        d,st=mind(l,w)
        for i in range(iters):
            sig=40 if i<iters/2 else 12
            w2=[[x+rng.gauss(0,sig),y+rng.gauss(0,sig),s] for x,y,s in w]
            if not valid_place(l,w2):continue
            d2,st2=mind(l,w2)
            if d2<=d: w,d,st=w2,d2,st2
            if d==0: break
        if d==0: found.append(w)
    return found
