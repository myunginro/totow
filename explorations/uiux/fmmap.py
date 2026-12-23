import cv2, numpy as np
W,H=1600,900
def L(i): return cv2.resize(cv2.imread(f'/tmp/shots/style{i}.png')[:,:,:3],(W,H),interpolation=cv2.INTER_AREA)
wc=L(2).astype(np.float32); bd=L(3); 
hsv=cv2.cvtColor(bd,cv2.COLOR_BGR2HSV)
white=((hsv[:,:,2]>235)&(hsv[:,:,1]<25)).astype(np.uint8)*255
sea=((hsv[:,:,0]>95)&(hsv[:,:,0]<112)&(hsv[:,:,2]>205)&(hsv[:,:,1]>90)).astype(np.uint8)*255
sea=cv2.morphologyEx(sea,cv2.MORPH_OPEN,np.ones((3,3),np.uint8))
coast=cv2.morphologyEx(sea,cv2.MORPH_GRADIENT,np.ones((3,3),np.uint8))
borders=cv2.bitwise_and(white,255-cv2.dilate(sea,np.ones((5,5),np.uint8)))
borders=cv2.ximgproc.thinning(borders) if hasattr(cv2,'ximgproc') else cv2.erode(borders,np.ones((2,2),np.uint8))
rng=np.random.default_rng(1)
def noise(s,sc=1):
    n=rng.normal(0,1,(H//sc,W//sc)).astype(np.float32); n=cv2.resize(n,(W,H))
    return cv2.GaussianBlur(n,(0,0),s) if s>0 else n
paper=np.array([215,232,242],np.float32)  # BGR cream #f2e8d7
grain=(noise(0.7)*0.03+noise(25,8)*0.05)[...,None]
def build(mono):
    g=cv2.cvtColor(wc.astype(np.uint8),cv2.COLOR_BGR2GRAY).astype(np.float32)[...,None]
    if mono:
        tint=paper*(0.55+0.45*(g/255))
    else:
        base=wc*0.55+g*0.45                      # desaturate
        base=base*np.array([0.88,0.95,1.02],np.float32)   # warm
        wash=paper*0.45+base*0.55
        tint=wash
    img=tint*(1+grain)
    rel=cv2.cvtColor(L(4),cv2.COLOR_BGR2GRAY).astype(np.float32)
    rel=cv2.GaussianBlur(rel,(0,0),2); shade=rel/ (cv2.GaussianBlur(rel,(0,0),25)+1)
    yy,xx=np.mgrid[0:H,0:W]
    hatch1=((np.mod(xx+yy,7)<1.2)).astype(np.float32); hatch2=((np.mod(xx-yy,7)<1.2)).astype(np.float32)
    landm=(255-cv2.dilate(sea,np.ones((3,3),np.uint8)))/255.0
    h=(np.clip((0.93-shade)*6,0,1)*hatch1+np.clip((0.80-shade)*6,0,1)*hatch2)*landm
    h=cv2.GaussianBlur(h,(0,0),0.5)[...,None]*0.45
    img=img*(1-h)+np.array([60,70,80],np.float32)*h
    seaf=(cv2.GaussianBlur(sea,(0,0),1.5)/255.0)[...,None]
    seacol=np.array([212,214,210],np.float32) if mono else np.array([214,206,190],np.float32)
    dist=cv2.distanceTransform(sea,cv2.DIST_L2,3)
    rip=((np.sin(dist*0.9)>0.82)&(dist<26)).astype(np.float32)[...,None]
    seaimg=seacol*(1+grain)*(1-0.25*rip)
    img=img*(1-seaf)+seaimg*seaf
    ink=np.array([40,52,62],np.float32)
    bl=(cv2.GaussianBlur(borders,(0,0),0.6)/255.0)[...,None]*0.75
    cl=(cv2.GaussianBlur(coast,(0,0),0.7)/255.0)[...,None]*0.95
    img=img*(1-bl)+ink*bl; img=img*(1-cl)+ink*cl
    # edge darkening of watercolour (pigment pooling) via original wash edges
    e=cv2.Canny(cv2.GaussianBlur(wc.astype(np.uint8),(5,5),0),20,60); e=cv2.GaussianBlur(e,(0,0),1.2)[...,None]/255.0
    img=img*(1-0.25*e)
    # vignette paper
    yy,xx=np.mgrid[0:H,0:W]; r=np.sqrt(((xx-W/2)/(W/2))**2+((yy-H/2)/(H/2))**2)[...,None]
    img=img*(1-0.22*np.clip(r-0.6,0,1))
    return np.clip(img,0,255).astype(np.uint8)
cv2.imwrite('fm/map_colour.jpg',build(False),[cv2.IMWRITE_JPEG_QUALITY,88])
cv2.imwrite('fm/map_mono.jpg',build(True),[cv2.IMWRITE_JPEG_QUALITY,88])
print(hasattr(cv2,'ximgproc'))
