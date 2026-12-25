"""The inventory screen, cut from the user's own painting (tools/oga/../inventory_src.png): a clean plate and loose pieces -> assets/pack/"""
import os,sys,numpy as np,cv2; from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); FIN=HERE+'/../assets/pack/'; OUT='/tmp/pack_bits/'; os.makedirs(FIN,exist_ok=True); os.makedirs(OUT,exist_ok=True)
SRC=sys.argv[1] if len(sys.argv)>1 else '/mnt/user-data/uploads/fa3b5c01-image.png'
src=np.asarray(Image.open(SRC).convert('RGB')).copy(); H,W=src.shape[:2]; a=src.copy(); rng=np.random.default_rng(4)
def cut(n,x0,y0,x1,y1): Image.fromarray(src[y0:y1,x0:x1]).save(OUT+n+'.png')
def wipe(x0,y0,x1,y1,sx=1215,sy=701,soft=6):
    """lay down the painting's own dark cloth (a plain patch at sx,sy), feathered at the seams"""
    ph,pw=33,360; p=src[sy:sy+ph,sx:sx+pw]; h,w=y1-y0,x1-x0; t=np.concatenate([p,p[::-1]],0); t=np.concatenate([t,t[:,::-1]],1); t=np.tile(t,(h//t.shape[0]+1,w//t.shape[1]+1,1))[:h,:w].astype(float)
    m=np.ones((h,w)); 
    if soft: r=np.minimum(np.arange(w),np.arange(w)[::-1])[None]; q=np.minimum(np.arange(h),np.arange(h)[::-1])[:,None]; m=np.clip(np.minimum(r,q)/soft,0,1)
    a[y0:y1,x0:x1]=(a[y0:y1,x0:x1]*(1-m[...,None])+t*m[...,None]).astype(np.uint8)
def inpaint(x0,y0,x1,y1,mask,r=4): a[y0:y1,x0:x1]=cv2.inpaint(a[y0:y1,x0:x1],mask.astype(np.uint8)*255,r,cv2.INPAINT_TELEA)
if __name__=='__main__':
    # loose pieces first
    for n,b in dict(tab_on=(112,92,380,178),tab_off=(420,95,668,175),i_weapon=(154,108,210,162),i_ring=(474,108,526,162),i_item=(762,106,808,162),i_mat=(1028,108,1078,160),i_key=(1328,106,1382,162),arr_l=(40,110,98,160),arr_r=(1574,110,1630,160),
      slot_on=(58,253,167,364),slot=(62,469,163,566),eq=(542,257,652,366),eq_on=(1006,257,1118,367),eq_hood=(542,257,652,366),eq_mail=(542,375,652,484),eq_glove=(542,493,652,602),eq_boot=(542,610,652,719),eq_shield=(1006,375,1118,484),eq_lamp=(1006,610,1118,719),
      frame=(1204,255,1328,380),div=(1204,390,1590,420),div2=(1204,470,1590,500),s_hp=(206,830,246,870),s_st=(472,828,508,872),s_at=(716,828,758,872),s_df=(944,828,982,872)).items(): cut(n,*b)
    json_=None
    wipe(24,90,1645,180); wipe(1512,14,1610,60); wipe(60,252,470,776); wipe(538,250,658,724); wipe(1002,250,1122,724); wipe(1196,246,1602,738)
    wipe(202,826,1440,876)
    # marks lifted off their dark ground
    for n in ('i_weapon','i_ring','i_item','i_mat','i_key','arr_l','arr_r','s_hp','s_st','s_at','s_df'):
        q=np.asarray(Image.open(OUT+n+'.png')).astype(float)[...,:3]; e=np.concatenate([q[0],q[-1],q[:,0],q[:,-1]]); g=np.median(e,0); d=np.abs(q-g).max(2); al=np.clip((d-(44 if n=='i_weapon' else 14))/26,0,1); al=np.maximum(al,cv2.morphologyEx((al>.5).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((5,5),np.uint8)))
        Image.fromarray(np.dstack([q,al*255]).astype(np.uint8)).save(OUT+n+'.png')
    # empty frames for whatever goes in them
    for n,m in (('eq',15),('eq_on',17),('slot_on',11),('frame',11)):
        q=np.asarray(Image.open(OUT+n+'.png')).copy(); h,w=q.shape[:2]; pt=src[701:734,1215:1575]; t=np.tile(np.concatenate([pt,pt[::-1]],0),(3,1,1)); c=t[:h-2*m,:w-2*m]
        if n=='eq_on' or n=='slot_on': c=np.clip(c.astype(int)+np.array([16,9,2]),0,255).astype(np.uint8)
        q[m:h-m,m:w-m]=c; Image.fromarray(q).save(OUT+n+'.png')
    # the ribbon, blank
    y0,y1,x0,x1=198,240,780,880; r=a[y0:y1,x0:x1]; m=cv2.dilate(((r[...,1].astype(int)>70)).astype(np.uint8),np.ones((5,5),np.uint8)); inpaint(x0,y0,x1,y1,m,6)
    # what Windows wrote over the lower right corner: mirrored from the left
    for y in range(856,919):
        for x in range(1232,1466): a[y,x]=a[y,1642-x]
    s=a[878:919,0:204][:,::-1].copy(); w=np.clip(np.arange(41)/6.,0,1)[:,None,None]; a[878:919,1464:1668]=(a[878:919,1464:1668]*(1-w)+s*w).astype(np.uint8)
    # the figure without the longsword, whatever he carries is laid over it
    x0,y0,x1,y1=860,430,985,660; m=np.zeros((y1-y0,x1-x0),np.uint8); q=np.array([[870,440],[884,440],[897,470],[912,500],[930,500],[933,512],[920,524],[968,632],[968,652],[954,648],[907,528],[890,524],[886,512],[896,504],[882,476],[870,456]]); cv2.fillPoly(m,[q-[x0,y0]],1); inpaint(x0,y0,x1,y1,cv2.dilate(m,np.ones((3,3),np.uint8)),5)
    Image.fromarray(a).save('/tmp/hx/p0.png'); Image.fromarray(a).save(FIN+'plate.webp',quality=93,method=6)
    # every piece on one sheet, its edge repeated once so nothing bleeds
    x=y=hh=0; S=Image.new('RGBA',(1024,1024)); B={}
    for f in sorted(os.listdir(OUT)):
        if f in('div2.png','s_wt.png'): continue
        q=np.pad(np.asarray(Image.open(OUT+f).convert('RGBA')),((2,2),(2,2),(0,0)),mode='edge'); h,w=q.shape[:2]
        if x+w>1024: x=0; y+=hh; hh=0
        S.paste(Image.fromarray(q),(x,y)); B[f[:-4]]=[x+2,y+2,w-4,h-4]; x+=w; hh=max(hh,h)
    S.crop((0,0,1024,y+hh)).save(FIN+'bits.png'); import json
    open(HERE+'/../scripts/pack_db.gd','w').write('extends RefCounted\n## Written by tools/pack_art.py - do not edit by hand.\nconst BITS := '+json.dumps(B)+'\n')
