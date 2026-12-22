"""Trabajos de render de los props propios de la Zona 01 (alien_models.py). uso: python3 alien_jobs.py > jobs.json
cat/col como en props_manifest (col = radio de colisión en m; None = sin colisión)."""
import json
J=[]
def add(id,proc,cat,col,**k): J.append(dict(id=id,proc=proc,cat=cat,col=col,**k))
for i in range(4): add(f'spire{i}','spire','tree',(.7,),seed=10+i,sz=[1,.8,1.2,.9][i],yaw=0)
for i in range(3): add(f'pods{i}','pods','prop',(.9,),seed=20+i,n=[4,6,5][i],sz=[1,1.2,.8][i])
for i in range(3): add(f'tendril{i}','tendril','bush',(.6,),seed=30+i,n=[3,5,4][i],sz=[1,1.2,.85][i])
for i in range(2): add(f'node{i}','node','prop',(1.4,),seed=40+i,sz=[1,.8][i])
for i in range(3): add(f'mound{i}','mound','rock',(1.6,),seed=50+i,sz=[1,1.3,.7][i])
for i in range(3): add(f'fungus{i}','fungus','small',None,seed=60+i,n=[3,4,2][i],sz=[1,1.2,.8][i])
add('crashpod','crashpod','prop',(1.6,),seed=70); add('crashpod1','crashpod','prop',(1.6,),seed=71,sz=1.2)
for i in range(2): add(f'barricade{i}','barricade','prop',(1.6,.6) if i==0 else (.6,1.6),seed=80+i,n=3,yaw=[0,90][i])
add('antenna','antenna','prop',(.7,),seed=90)
add('hivegate','hivegate','cave',None,seed=95,yaw=45)
if __name__=='__main__': print(json.dumps(J))
