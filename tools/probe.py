import json,sys,random
from sim import Sim,play,valid_place
from solve import rand_wells
lv=json.load(open('levels_raw.json'))
def probe(l,n):
    rng=random.Random(1);h={0:0,1:0,2:0,3:0};ex=None
    for _ in range(n):
        w=rand_wells(l,rng)
        if not valid_place(l,w):continue
        s=play(l,w);h[s]+=1
        if s and (ex is None or s>ex[0]): ex=(s,w)
    return h,ex
if __name__=="__main__":
    for i in sys.argv[2:]:
        print(i,probe(lv[int(i)-1],int(sys.argv[1])))
