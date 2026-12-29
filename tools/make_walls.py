# Copyright (C) 2026 boyaloxer
# SPDX-License-Identifier: GPL-2.0-only
"""Draws the backgrounds water, chrome, midnight, bloom and print: python3 tools/make_walls.py, then tools/make_glass.py  (needs pillow, numpy, scipy, cairocffi)"""
import numpy as np, math, random
from PIL import Image
from scipy.ndimage import gaussian_filter as gf, map_coordinates as mc
def ss(a,b,x): t=np.clip((x-a)/(b-a+1e-9),0,1); return t*t*(3-2*t)
def field(seed):
    g=np.random.default_rng(seed).standard_normal((64,64)).astype(np.float32); g=gf(g,.75,mode="wrap"); g/=g.std()
    return lambda x,y: mc(g,[(y%64),(x%64)],order=3,mode="grid-wrap")
STOPS=np.array([[.55,.93,.97],[.52,.70,1.0],[.62,.52,.98],[.90,.52,.95],[1.0,.60,.74],[1.0,.80,.66],[1.0,.95,.80],[.78,.98,.90]])
def film(p,a=0,b=1): # the colours a thin film goes round in
    p=np.mod(p,1)*len(STOPS); k=np.floor(p).astype(int); t=(p-k); t=(t*t*(3-2*t))[...,None]; return STOPS[k%len(STOPS)]*(1-t)+STOPS[(k+1)%len(STOPS)]*t
def grid(W,H,unit): Y,X=np.mgrid[0:H,0:W].astype(np.float32); return (X-W/2)/unit,(Y-H/2)/unit
def chrome(W,H,unit,seed=7,ang=-.95,off=(0,0),zoom=1.0,calm=False): # calm: a phone has words on its upper half
    x,y=grid(W,H,unit); x,y=(x+off[0])*zoom,(y+off[1])*zoom; c,s=math.cos(ang),math.sin(ang); u,v=x*c-y*s,x*s+y*c; u=u*.62 # it flows along one way
    n=[field(seed*10+i) for i in range(9)]
    q0,q1=n[0](u*1.5,v*1.5),n[1](u*1.5+5,v*1.5+9); r0,r1=n[2](u*1.7+.55*q0,v*1.7+.55*q1),n[3](u*1.7+.55*q1+3,v*1.7+.55*q0+8)
    a,b=u*1.5+.62*r0+.18*q1,v*1.5+.62*r1; f=n[4](a,b)+.32*n[5](a*2.1+7,b*2.1)+.07*n[6](a*5,b*5+4)
    px=unit/zoom; gy,gx=np.gradient(f); gx*=px;gy*=px; sl=np.hypot(gx,gy); m=1/np.sqrt(1+(sl*.20)**2); nx,ny=gx*.20*m,gy*.20*m
    ph=f*2.35; band=.5+.5*np.sin(2*np.pi*ph) # sheets that lie over each other
    dark=ss(.24,.04,band)*ss(-.9,.5,n[7](u*1.1+3,v*1.1)+.4*q0); lip=np.exp(-((band-.26)/.035)**2)
    env=.5+.5*np.sin(3.1*(nx*.7-ny*1.0)*2.1+f*1.5+.6); base=np.array([.40,.44,.53])[None,None]*(1-env[...,None])+np.array([.86,.88,.93])[None,None]*env[...,None]
    fold=.5+.5*np.sin(2*np.pi*(f*9+.35*r0)); w=ss(.35,1.9,sl*.55)[...,None]; base=base*(1-.34*w*ss(.62,.98,fold)[...,None])+.16*w*ss(.80,1,1-fold)[...,None] # fine folds where it is stretched
    sat=ss(-.15,1.35,n[8](u*1.9+.3*r1,v*1.9)+.35*r0)[...,None]; col=film(f*.95+nx*.55-ny*.4+.10*q0); im=base*(1-.80*sat)+(col*(.60+.46*base))*.80*sat*1.08
    im=im*(1-.94*dark[...,None])+np.array([.035,.035,.065])*.94*dark[...,None]; edge=.35+.65*film(f*3+.2); im=im+(1-im)*np.clip(lip*.75*ss(.02,.6,sl),0,1)[...,None]*edge
    spec=np.clip(nx*-.55+ny*-.75,0,1)**2*ss(.35,.9,band)*ss(.55,.95,env); hot=np.clip(spec*2.6,0,1); im=im+(1-im)*hot[...,None]*np.array([1,.97,.90])
    halo=gf(hot*ss(.5,1.6,n[6](u*1.2,v*1.2)+.5),unit*.035)*1.5; im=im+(1-im)*np.clip(halo,0,.85)[...,None]*np.array([1,.90,.76])
    rng=np.random.default_rng(1); st=(rng.random((H,W))>.9992)*rng.random((H,W)); st=np.clip(gf(st,.7)*7,0,1)*dark; im=im+st[...,None]*.8
    if calm: t=np.linspace(0,1,H)[:,None,None]; k=.70*ss(.34,.04,t)+.34*ss(.60,.44,t)*(1-ss(.34,.04,t)); im=im*(1-k)+np.array([.03,.028,.06])*k*.6
    return np.clip(im,0,1)

def grain(W,H,unit,seed): # a worn dark cloth, scanned
    x,y=grid(W,H,unit); r=np.random.default_rng(seed); n=[field(seed*7+i) for i in range(4)]; k=unit/390
    y2=y+.012*n[0](x*2,y*2)+.02*n[1](x*.8,y*.8); weave=.5+.5*np.sin(2*np.pi*y2*118)*(.7+.3*np.sin(2*np.pi*(x+y2*.4)*92)); big=.5+.5*np.clip(n[2](x*1.1,y*.9)*.6+n[3](x*2.6,y*2)*.25,-1,1)
    noise=gf(r.standard_normal((H,W)),.55*k); noise/=noise.std(); v=.050+.20*big**1.5*(.50+.50*weave)+.030*noise*(.4+big)
    lines=np.zeros(W)
    for _ in range(26): lines[int(r.uniform(0,W))]=r.uniform(.2,1)
    lines=gf(lines,.5*k)*2; v=v+(lines[None]*(.35+.65*(n[3](x*.2+4,y*3)>.1))*.10)
    return np.clip(v,0,1)[...,None]*np.array([1,1,1.03]),noise,big
def draw(W,H,f):
    import cairocffi as ca; s=ca.ImageSurface(ca.FORMAT_A8,W,H); c=ca.Context(s); f(c); return np.frombuffer(s.get_data(),np.uint8).reshape(H,s.get_stride())[:,:W].astype(np.float32)/255
def bloom(W,H,unit,seed=4,low=0): # wild vines on cloth: hologram foil, cut out
    base,noise,_=grain(W,H,unit,seed); x,y=grid(W,H,unit); R=random.Random(seed); T=2*math.pi
    import cairocffi as ca; blooms=[]
    def plant(c):
        c.set_line_cap(1); c.set_line_join(1); c.translate(W/2,H/2+low*unit); c.scale(unit,unit); hw,hh=W/unit/2,H/unit/2
        def leaf(px,py,a,l,w=.42): c.save(); c.translate(px,py); c.rotate(a); c.move_to(0,0); c.curve_to(l*.25,-l*w,l*.7,-l*w*.8,l,0); c.curve_to(l*.7,l*w*.8,l*.25,l*w,0,0); c.fill(); c.restore()
        def flower(px,py,r,a): # five notched petals round a small eye, with a little air round it
            for x0,y0,r0 in blooms:
                if math.hypot(px-x0,py-y0)<(r+r0)*.80: return
            blooms.append((px,py,r)); c.save(); c.set_operator(ca.OPERATOR_CLEAR); c.arc(px,py,r*1.10,0,7); c.fill(); c.restore()
            tilt=R.uniform(0,T); sq=R.choice((1,.9,.72,.55)); c.save(); c.translate(px,py); c.rotate(tilt); c.scale(1,sq); c.rotate(a)
            for k in range(5):
                L=R.uniform(.88,1.12)*r; w=R.uniform(.50,.60)*r; c.save(); c.rotate(k*T/5+R.uniform(-.08,.08)); c.move_to(r*.09,0); c.curve_to(L*.22,-w*.55,L*.52,-w*1.02,L*.88,-w*.62); c.curve_to(L*1.02,-w*.42,L*1.02,-w*.20,L*.86,0); c.curve_to(L*1.02,w*.20,L*1.02,w*.42,L*.88,w*.62); c.curve_to(L*.52,w*1.02,L*.22,w*.55,r*.09,0); c.fill(); c.restore()
            c.set_operator(ca.OPERATOR_CLEAR); c.set_line_width(r*.045)
            for k in range(5): c.save(); c.rotate((k+.5)*T/5); c.move_to(r*.10,0); c.line_to(r*.62,0); c.stroke(); c.restore()
            c.set_line_width(r*.035)
            for k in range(9): q=k*T/9+R.uniform(-.2,.2); l=R.uniform(.24,.42)*r; c.move_to(0,0); c.line_to(l*math.cos(q),l*math.sin(q)); c.stroke(); c.arc(l*math.cos(q),l*math.sin(q),r*.042,0,7); c.fill()
            c.restore()
        def bud(px,py,r,a): leaf(px,py,a,r*1.5,.38); leaf(px,py,a+.45,r*1.0,.22); leaf(px,py,a-.45,r*1.0,.22)
        def stem(px,py,a,n,st,w,bend,dep=0):
            for i in range(n):
                c.set_line_width(max(.0022,w*(1-i/n*.8))); a+=bend*(1+.5*math.sin(i*.6))+R.uniform(-.10,.10); qx,qy=px+st*math.cos(a),py+st*math.sin(a); c.move_to(px,py); c.line_to(qx,qy); c.stroke(); px,py=qx,qy; t=i/n
                if i>2 and R.random()<.62: sd=R.choice((-1,1)); leaf(px,py,a+sd*R.uniform(.5,1.1),R.uniform(.035,.075)*(1-.3*t))
                if dep<2 and i>2 and R.random()<.12: stem(px,py,a+R.choice((-1,1))*R.uniform(.5,1.0),int(n*.55),st*.82,w*.6,-bend*1.3,dep+1)
                if t>.30 and R.random()<.2: bud(px+R.gauss(0,.02),py+R.gauss(0,.02),R.uniform(.018,.03),R.uniform(0,T))
                if t>.30 and R.random()<.24:
                    rr=R.uniform(.045,.088); [flower(px+R.gauss(0,rr*1.1),py+R.gauss(0,rr*1.1),rr*R.uniform(.7,1.05),R.uniform(0,T)) for _ in range(R.randint(1,3))]
            flower(px,py,R.uniform(.035,.055),R.uniform(0,T))
        stem(-hw-.03,hh*.86,-.55,26,.040,.015,.012); stem(hw+.03,-hh*.02,math.pi+.28,24,.036,.014,-.020); stem(hw+.03,hh*.80,math.pi+.55,28,.038,.017,.010); stem(hw*.55,hh+.04,-1.9,20,.040,.013,.022)
        if hw>.8: stem(-hw-.03,-hh*.3,.35,26,.040,.014,-.016); stem(-hw*.3,hh+.04,-1.2,22,.040,.013,-.02); stem(hw*.4,-hh-.04,1.9,20,.036,.012,.02)
        for _ in range(int(16*hw*2)): leaf(R.uniform(-hw,hw),R.uniform(-hh*.35,hh),R.uniform(0,T),R.uniform(.014,.05),.34)
    m=draw(W,H,plant); n=[field(90+seed+i) for i in range(3)]; p=.50*n[0](x*1.9,y*1.9)+.30*n[1](x*4.5,y*4.5)+.35*(x-y); foil=film(p); white=ss(.25,1.1,n[2](x*1.7+3,y*1.7))[...,None]; foil=foil*(1-white)+white; foil=np.clip(foil*(1+.085*noise[...,None]),0,1)
    glow=gf(m,unit*.03)[...,None]*film(p)*.10; ed=np.clip(m-gf(m,unit*.0035),0,1)[...,None]; return np.clip(base*(1-m[...,None])+glow+m[...,None]*(foil+.3*ed),0,1)
def midnight(W,H,unit,seed=2): # electric blue going into black, and one hot streak of light
    x,y=grid(W,H,unit); hh=H/unit/2; t=(y+hh)/(2*hh); n=[field(200+seed+i) for i in range(4)]
    g=np.stack([np.interp(t,[0,.30,.56,.74,1],v) for v in ((.015,.02,.05,.012,.004),(.02,.03,.16,.02,.006),(.30,.62,.98,.16,.02))],-1); smoke=n[0](x*1.0+.4*n[1](x*1.4,y*1.4),y*1.2+.4*n[2](x*1.3,y*1.3)); g*=(1+.36*np.clip(smoke,-1.6,1.6)*ss(1,.35,t))[...,None]
    im=g; hx=.02 # long exposures of light, passing
    def trail(y0,amp,wid,col,k,bright):
        nonlocal im
        yy=y-(y0+amp*np.sin((x+k)*1.15)+.10*x); core=np.exp(-(yy/wid)**2); soft=np.exp(-np.abs(yy)/(wid*7)); fade=ss(-W/unit/2-.1,W/unit/2*.6,x)*.75+.25; im=im+(np.clip(core*1.2,0,1)[...,None]*(np.array(col)*.5+.5)+soft[...,None]*np.array(col)*.42)*(bright*fade)[...,None]
    b=hh*.40
    for i,(d,w,c,br) in enumerate(((0,.0085,(1,.52,.08),1),(.030,.0045,(1,.36,.05),.85),(.052,.0030,(1,.70,.25),.7),(.085,.0065,(1,.28,.04),.7),(-.028,.0030,(1,.80,.45),.6),(.125,.0030,(1,.45,.12),.5),(.165,.0022,(.9,.25,.10),.45))): trail(b+d,.055+.02*i/6,w,c,.3+i*.035,br)
    ref=ss(.02,.35,y-b)*np.exp(-(y-b-.08)/.26)*(y>b); im=im+ref[...,None]*np.array([.62,.24,.03])*(.55+.45*np.sin(2*np.pi*(y*46+n[3](x*3,y*9))))[...,None]*.42
    im=im+np.random.default_rng(3).normal(0,.011,(H,W,1)); return np.clip(im/(1+.10*im),0,1)
def dots(W,H,unit,seed=6,calm=False): # ink on grey paper: black brushwork, and a red print of slanted dots that is a little off
    x,y=grid(W,H,unit); n=[field(300+seed+i) for i in range(5)]; q=n[0](x*1.1,y*1.1); ff=lambda x,y:n[1](x*.95+.55*n[0](x*1.1,y*1.1),y*.95+.5*n[2](x*1.2,y*1.2))+(3.2*ss(.20,-.36,y+.22*x) if calm else 0)
    im=np.ones((H,W,3))*np.array([.80,.80,.80]); im*=(1+.012*np.random.default_rng(2).standard_normal((H,W)))[...,None]
    f=ff(x,y); gy,gx=np.gradient(f); wd=.10+.55*np.clip(np.cos(np.arctan2(gy,gx)-.6),0,1)**2; aa=np.hypot(gx,gy)*1.2+1e-6
    for lv in (-.55,.55): d=np.abs(f-lv)-wd*.42; im=im*(1-ss(aa,-aa,d)[...,None])+np.array([.035,.035,.04])*ss(aa,-aa,d)[...,None]
    c=1/46; sk=.34; X=x+.030+y*sk*0; Y=y-.018; iy=np.floor(Y/c); xs=X/c+Y/c*sk; ix=np.floor(xs); cx=(ix+.5-(iy+.5)*sk)*c; cy=(iy+.5)*c; F=ff(cx,cy); e=1e-2; G=ff(cx+e,cy)-F; G2=ff(cx,cy+e)-F; w2=.10+.55*np.clip(np.cos(np.arctan2(G2,G)-.6),0,1)**2; on=(np.minimum(np.abs(F+.55),np.abs(F-.55))-w2*.42-.10)<0; fr=((np.minimum(np.abs(F+.55),np.abs(F-.55))-w2*.42-.10)<.10)&~on&((ix+iy)%3==0)
    u=xs-ix-.5; v=Y/c-iy-.5; k=c*unit; rr=lambda a,b,r:np.hypot(np.maximum(np.abs(u)-a+r,0),np.maximum(np.abs(v)-b+r,0))-r; m=ss(1/k,-1/k,rr(.40,.40,.20))*on+ss(1/k,-1/k,rr(.13,.42,.10))*fr
    return np.clip(im*(1-m[...,None])+np.array([.93,.05,.05])*m[...,None],0,1)
def net(x,y,t=.0,n=5): # light on the floor of a pool: many bent waves, and where they meet it is bright
    px,py=np.mod(x*2*np.pi,2*np.pi)-250.,np.mod(y*2*np.pi,2*np.pi)-250.; ix,iy=px.copy(),py.copy(); c=np.ones_like(px)
    for k in range(n):
        q=t*(1-3.5/(k+1)); ix,iy=px+np.cos(q-ix)+np.sin(q+iy),py+np.sin(q-iy)+np.cos(q+ix); c+=1/np.hypot(px/(np.sin(ix+q)/.005),py/(np.cos(iy+q)/.005))
    return np.clip(np.abs(1.17-(c/n)**1.4),0,None)**8
def pool(W,H,unit,seed=3,view=.0,pal="sea",scale=1.0,t=23.4,soft=1.0):
    """view: 0 seen from right above, up to 1: it runs away to the back"""
    Y,X=np.mgrid[0:H,0:W].astype(np.float32); x,y=(X-W/2)/unit,(Y-H/2)/unit; h=H/unit
    u,v=x*(1+view*(1-(y/h+.5))*1.5),(y/h+.5)**(1-.45*view)*h*(1+.9*view)
    a=[field(400+seed+i) for i in range(5)]; w0,w1=a[0](u*.9,v*1.2),a[1](u*.9+4,v*1.2+7); u2,v2=(u+.050*w0+.016*a[2](u*3,v*4))*scale,(v+.050*w1+.016*a[3](u*3+5,v*4))*scale
    c1=np.clip(net(u2*.62,v2*.62,t),0,1.6); c2=np.clip(net(u2*.98+.37,v2*.98+.11,t*1.3+5),0,1.6); f=gf(c1,unit*.0022*soft)*.85+gf(c2,unit*.004*soft)*.32; g=gf(f,unit*.03)*.8+gf(f,unit*.10)*.7
    swell=.5+.5*np.clip(a[4](u*.8,v*1.1)*.5+.25*w0,-1,1); v0=np.clip(.16+.30*swell+.30*g+.62*f,0,1.35)
    P=dict(sea=[(0,(.10,.33,.45)),(.25,(.20,.50,.60)),(.5,(.45,.72,.77)),(.78,(.80,.92,.92)),(1.1,(1,1,.985))],
           iris=[(0,(.32,.30,.56)),(.25,(.46,.45,.70)),(.5,(.67,.67,.85)),(.78,(.89,.89,.96)),(1.1,(1,1,1))])[pal]
    return np.stack([np.interp(v0,[p for p,_ in P],[q[i] for _,q in P]) for i in range(3)],-1)
def deep(W,H,unit): # for the phone: darker where the words are
    a=pool(W,H,unit,3,0,"sea",1.55,soft=1.5); t=np.linspace(0,1,H)[:,None,None]; k=.62*ss(.62,.05,t)+.20; return a*(1-k)+np.array([.035,.20,.29])*k
if __name__=="__main__": # the five backgrounds of the phone
    import os; W,H,U=1080,2280,1080; to=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","Media","wall")
    for n,a in (("water",deep(W,H,U)),("chrome",chrome(W,H,U,5,-.9,zoom=1.45,calm=True)),("bloom",bloom(W,H,U,12,low=.33)),("midnight",midnight(W,H,U)),("print",dots(W,H,U,calm=True))): Image.fromarray((a*255).round().astype(np.uint8)).resize((512,1024),Image.LANCZOS).save(f"{to}/{n}.tga")
