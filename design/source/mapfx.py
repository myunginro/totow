import cv2, numpy as np
W,H=1600,900
def load(i): return cv2.resize(cv2.imread(f'/tmp/shots/style{i}.png')[:,:,:3],(W,H),interpolation=cv2.INTER_AREA)
rng=np.random.default_rng(3)
def noise(sigma=1.0,scale=1):
    n=rng.normal(0,1,(H//scale,W//scale)).astype(np.float32)
    n=cv2.resize(n,(W,H)); 
    if sigma>0: n=cv2.GaussianBlur(n,(0,0),sigma)
    return n/ (n.std()+1e-6)
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
rad=np.sqrt(((xx-W/2)/(W/2))**2+((yy-H/2)/(H/2))**2)
def vign(img,k=0.5,p=2.2,col=(0,0,0)):
    v=np.clip(rad,0,1.5)**p*k
    v=np.clip(v,0,1)[...,None]
    return (img*(1-v)+np.array(col,np.float32)*v)
def f(i): return i.astype(np.float32)
def out(name,img): cv2.imwrite(f'/home/claude/uiux/maps2/{name}.jpg',np.clip(img,0,255).astype(np.uint8),[cv2.IMWRITE_JPEG_QUALITY,84])
def grade(img,mul=(1,1,1),add=(0,0,0)): return img*np.array(mul,np.float32)+np.array(add,np.float32)
def desat(img,a):
    g=cv2.cvtColor(np.clip(img,0,255).astype(np.uint8),cv2.COLOR_BGR2GRAY).astype(np.float32)[...,None]
    return img*(1-a)+g*a
def pal_map(img,pal):
    pal=np.array(pal,np.float32)[:,::-1]  # rgb->bgr
    lab=cv2.cvtColor(np.clip(img,0,255).astype(np.uint8),cv2.COLOR_BGR2LAB).astype(np.float32)
    pl=cv2.cvtColor(pal[None].astype(np.uint8),cv2.COLOR_BGR2LAB)[0].astype(np.float32)
    d=((lab[:,:,None,:]-pl[None,None])**2).sum(-1)
    return pal[d.argmin(-1)]
hexc=lambda h:[int(h[i:i+2],16) for i in (1,3,5)]

# 1 Euro: cardboard board, table vignette (dark walnut)
e=f(load(6)); e=e*(1+0.03*noise(0.6)[...,None]); e=vign(e,0.45,3.2,(30,45,70)); out('euro',e)
# 2 Lithograph: limited inks + halftone + misregistration
a=f(load(3))*0.8+f(load(1))*0.2; a=cv2.GaussianBlur(a,(0,0),1.2)
pal=[hexc(c) for c in ['#efe3c6','#e2cfa3','#c43d2b','#e08a5f','#1f3557','#5b7a9a','#d9a23a','#6f8f5a','#2a221b','#b9a98a','#9c5aa0','#bdbab0','#d8d0bc','#3f7f4a','#5a87b8','#e9e4d8']]
L=pal_map(a,pal)
h3=cv2.cvtColor(load(3),cv2.COLOR_BGR2HSV)
seam=((h3[:,:,0]>95)&(h3[:,:,0]<112)&(h3[:,:,2]>205)&(h3[:,:,1]>90)).astype(np.uint8)
seam=cv2.morphologyEx(seam,cv2.MORPH_OPEN,np.ones((3,3),np.uint8))[...,None]>0
wave=(np.sin(yy*0.55+np.sin(xx*0.02)*4)>0.75)[...,None]
L=np.where(seam, np.where(wave,np.array(hexc('#7d9fb0')[::-1],np.float32),np.array(hexc('#b7cdd0')[::-1],np.float32)), L)
g=cv2.cvtColor(np.clip(a,0,255).astype(np.uint8),cv2.COLOR_BGR2GRAY).astype(np.float32)/255
cell=6; cx=(xx%cell)-cell/2; cy=(yy%cell)-cell/2; dist=np.sqrt(cx**2+cy**2)/(cell/2)
dots=(dist<np.clip((0.75-g)*1.8,0,1.2)).astype(np.float32)[...,None]
L=L*(1-0.35*dots)
M=np.roll(L,(2,-2),(0,1)); L=L*0.85+M*0.15
L=L*(1+0.04*noise(0.8)[...,None]); out('litho',vign(L,0.35,2.5,(40,60,90)))
# 3 Mid-century: recolour board map to atomic palette + grain
m=f(load(3))
pal=[hexc(c) for c in ['#f3ead7','#2f8f88','#1d5c63','#e0a630','#e2674a','#8aa05a','#b8b2a0','#3d6fa3','#7a5a8c','#c96b4b','#ffffff','#2b2b2b']]
M=pal_map(cv2.GaussianBlur(m,(0,0),1.0),pal); M=M*(1+0.05*noise(0.5)[...,None]); out('midcentury',vign(M,0.25,2.5,(40,40,40)))
# 4 Hand painted: stylize relief + warm + canvas
h=load(4); hp=cv2.stylization(h,sigma_s=40,sigma_r=0.35).astype(np.float32)
hp=grade(hp,(0.92,1.0,1.1),(0,4,10)); canv=(np.sin(xx*1.3)*np.sin(yy*1.3))[...,None]*4+noise(0.7)[...,None]*5
hp=hp+canv; out('painted',vign(hp,0.6,2.4,(20,30,45)))
# 5 Block print: two inks on cream: black keylines + red owned areas, posterized
b=load(3); gray=cv2.cvtColor(b,cv2.COLOR_BGR2GRAY)
edges=cv2.Canny(cv2.GaussianBlur(b,(3,3),0),40,110); edges=cv2.dilate(edges,np.ones((2,2),np.uint8))
hsv=cv2.cvtColor(b,cv2.COLOR_BGR2HSV); sat=hsv[:,:,1].astype(np.float32)/255; val=hsv[:,:,2].astype(np.float32)/255
cream=np.array(hexc('#ece2cc')[::-1],np.float32); red=np.array(hexc('#b8322a')[::-1],np.float32); ink=np.array(hexc('#1a1714')[::-1],np.float32)
B=np.ones((H,W,3),np.float32)*cream
water=(hsv[:,:,0]>95)&(hsv[:,:,0]<115)&(sat>0.35)&(val>0.6)
wood=noise(0)[...,None]; grain=(np.sin(yy*0.9+noise(8)*6)[...,None]>0.6)
B=np.where(water[...,None]&grain, ink*0.25+cream*0.75, B)
owned=(sat>0.3)&~water
tone=(val<0.62)
B=np.where((owned&tone)[...,None], red, B)
B=np.where((owned&~tone)[...,None], red*0.55+cream*0.45, B)
B=np.where((edges>0)[...,None], ink, B)
spk=(noise(0)>1.9)[...,None]; B=np.where(spk&(B[:,:,0:1]<200), cream, B)
out('blockprint',vign(B,0.2,3,(60,55,50)))
# 6 Anno: warm, saturated, golden hour, bloom
an=f(load(4)); hsv=cv2.cvtColor(np.clip(an,0,255).astype(np.uint8),cv2.COLOR_BGR2HSV).astype(np.float32); hsv[:,:,1]*=1.25; an=cv2.cvtColor(np.clip(hsv,0,255).astype(np.uint8),cv2.COLOR_HSV2BGR).astype(np.float32)
an=grade(an,(0.85,1.0,1.12),(0,6,14)); bl=cv2.GaussianBlur(an,(0,0),12); an=an*0.85+bl*0.25
out('anno',vign(an,0.7,2.2,(15,30,25)))
# 7 Frostpunk: cold desaturated, frost creeping from edges, snow speckle
fp=f(load(4)); fp=desat(fp,0.75); fp=grade(fp,(1.15,1.0,0.85),(10,0,-10))
frost=np.clip((rad-0.92)*2.5+0.08*noise(10,8),0,1)[...,None]
fp=fp*(1-frost)+np.array([245,238,228],np.float32)*frost
snow=(noise(0.6,2)>2.8)[...,None]*40; fp=fp+snow
out('frostpunk',vign(fp,0.55,2.5,(40,25,15)))
# 8 StarCraft: dark, contrasty, fog of war away from the blue player
sc=f(load(4)); hsv=cv2.cvtColor(load(3),cv2.COLOR_BGR2HSV)
blue=((hsv[:,:,0]>100)&(hsv[:,:,0]<115)&(hsv[:,:,1]>120)&(hsv[:,:,2]<230)).astype(np.uint8)
seen=cv2.GaussianBlur(cv2.dilate(blue,np.ones((61,61),np.uint8)).astype(np.float32),(0,0),25)[...,None]
sc=(sc-128)*1.2+110
fog=desat(sc,0.85)*0.35
sc=sc*seen+fog*(1-seen)
out('starcraft',vign(sc,0.6,2.2,(0,0,0)))
# 9 Bad North: muted pastel, soft, dark slate sea
bn=f(load(0)); hsv=cv2.cvtColor(load(1),cv2.COLOR_BGR2HSV)
sea=((hsv[:,:,0]>=75)&(hsv[:,:,0]<=110)&(hsv[:,:,1]>=6)&(hsv[:,:,1]<=55)&(hsv[:,:,2]>140)).astype(np.float32)
sea=cv2.morphologyEx(sea,cv2.MORPH_OPEN,np.ones((5,5),np.uint8))
sea=cv2.GaussianBlur(sea,(0,0),2)[...,None]
bn=desat(bn,0.45); bn=bn*0.8+np.array([200,215,210],np.float32)*0.2
bn=bn*(1-sea)+np.array([82,74,62],np.float32)*sea
bn=cv2.GaussianBlur(bn,(0,0),0.8); out('badnorth',vign(bn,0.5,2.6,(50,45,40)))
# 10 Old World: atlas, deepened, sepia sea, slight teal shadows
ow=f(load(1)); ow=grade(ow,(0.9,0.97,1.03)); ow=desat(ow,0.15); out('oldworld',vign(ow,0.55,2.4,(35,40,30)))
print('ok')
