// Tiny software renderer for creatures made of round cones, ellipsoids and membranes -> pixel art.
// gcc -O3 -march=native -ffast-math -shared -fPIC -o beast.so tools/beast.c -lm
#include <math.h>
#include <string.h>
#include <stdlib.h>
typedef struct { float t, a[3], b[3], c[3], ra, rb, m[9], c1[3], c2[3], pat, em, al; } P;   // 30 floats
static float h3(float a, float b, float c){ float v = sinf(floorf(a)*127.1f+floorf(b)*311.7f+floorf(c)*74.7f)*43758.5453f; return v-floorf(v); }
static const float SY=0.60f, CZ=0.80f;
static float ct, sn; static int W,H; static float *Z,*N,*C; static unsigned char *E,*A;
static void w2v(const float *p, float *v){ float x=p[0]*ct-p[1]*sn, y=p[0]*sn+p[1]*ct; v[0]=x; v[1]=y*SY-p[2]*CZ; v[2]=y*CZ+p[2]*SY; }
static void v2w(const float *v, float *p){ float x=v[0], y=v[1]*SY+v[2]*CZ, z=-v[1]*CZ+v[2]*SY; p[0]=x*ct+y*sn; p[1]=-x*sn+y*ct; p[2]=z; }
static void put(int i,int j,float d,const float *nv,const P*p,const float *loc,float along){
  int k=j*W+i; if(d<=Z[k]) return; Z[k]=d; A[k]=1; float nw[3]; v2w(nv,nw);
  // light from the upper left of the screen, a little from the front
  float up=nw[2], x=nv[0], fr=nw[0]*sn+nw[1]*ct; float lam=-0.50f*x+0.80f*up; if(lam<0)lam=0; if(lam>1)lam=1; if(fr>0)lam+=0.24f*fr;
  float sh=0.42f+0.72f*lam, m=0, q=1; int pt=(int)p->pat;
  switch(pt){
    case 1: q=0.86f+0.24f*h3(loc[0]*0.9f,loc[1]*0.9f,loc[2]*0.35f); m=nw[2]<-0.15f; break;                    // fur, pale belly
    case 2: { float u=loc[0]*0.45f+100, v=loc[2]*0.45f+100, r=floorf(v); float f=u+0.5f*fmodf(r,2); q=(f-floorf(f)<0.25f||v-r<0.25f)?0.74f:1.04f; m=nw[2]<-0.2f; break; }   // scales
    case 3: m=fmodf(along*6+100,1)<0.42f; q=0.92f+0.14f*h3(loc[0],loc[1],loc[2]); break;                       // rings
    case 4: m=h3(loc[0]*0.36f+9,loc[1]*0.36f,loc[2]*0.36f)>0.66f; q=0.92f+0.14f*h3(loc[0],loc[1],loc[2]); break; // spots
    case 5: q=0.72f+0.30f*h3(loc[0]*0.3f,loc[1]*0.3f,loc[2]*0.3f)+0.20f*h3(loc[0]*0.7f,loc[1]*0.7f,loc[2]*0.7f); m=h3(loc[0]*0.24f+3,loc[1]*0.24f,loc[2]*0.24f)>0.80f; break; // rock
    case 6: m=along; q=0.92f+0.13f*h3(loc[0],loc[1],loc[2]); break;                                              // blend root -> tip
    case 7: m=(up>0.45f); q=0.88f+0.2f*h3(loc[0]*0.8f,loc[1]*0.8f,loc[2]*0.8f); break;                          // something lies on top
    case 8: { float s=sinf(loc[0]*0.55f+sinf(loc[2]*0.4f)*1.2f); m=s>0.45f; q=0.92f+0.14f*h3(loc[0],loc[1],loc[2]); break; } // tiger
    default: q=0.93f+0.12f*h3(loc[0]*0.7f,loc[1]*0.7f,loc[2]*0.7f); m=nw[2]<-0.25f&&pt==0; }
  if(m>1)m=1; int e=p->em>0.5f; if(e) sh=0.86f+0.26f*lam; 
  for(int c=0;c<3;c++){ float v=(p->c1[c]*(1-m)+p->c2[c]*m)*q*sh; if(!e){ float w=c==0?0.94f+0.1f*sh:(c==1?0.95f+0.06f*sh:1.10f-0.1f*sh); v*=w; } C[k*3+c]=v; }
  E[k]=e; N[k]=p->al; }
void render(const P *ps, int n, float th, int w, int h, float ox, float oy, float *z, float *col, unsigned char *em, unsigned char *al, float *alpha){
  W=w;H=h;Z=z;C=col;E=em;A=al;N=alpha; ct=cosf(th); sn=sinf(th);
  for(int i=0;i<w*h;i++){Z[i]=-1e9f;E[i]=0;A[i]=0;N[i]=1;} memset(C,0,sizeof(float)*3*w*h);
  for(int q=0;q<n;q++){ const P*p=ps+q; float a[3],b[3]; w2v(p->a,a); w2v(p->b,b);
    if(p->t<0.5f){ float L=sqrtf((a[0]-b[0])*(a[0]-b[0])+(a[1]-b[1])*(a[1]-b[1])+(a[2]-b[2])*(a[2]-b[2])); int st=(int)(L*2.2f)+1;
      for(int s=0;s<=st;s++){ float t=(float)s/st, r=p->ra+(p->rb-p->ra)*t, cx=a[0]+(b[0]-a[0])*t+ox, cy=a[1]+(b[1]-a[1])*t+oy, cd=a[2]+(b[2]-a[2])*t; if(r<0.5f)r=0.5f;
        for(int j=(int)floorf(cy-r);j<=cy+r;j++) for(int i=(int)floorf(cx-r);i<=cx+r;i++){ if(i<0||j<0||i>=w||j>=h) continue; float dx=i+0.5f-cx, dy=j+0.5f-cy, r2=r*r-dx*dx-dy*dy; if(r2<0) continue; float dz=sqrtf(r2); float nv[3]={dx/r,dy/r,dz/r}, pv[3]={i+0.5f-ox,j+0.5f-oy,cd+dz}, pw[3], loc[3]; v2w(pv,pw); for(int c=0;c<3;c++)loc[c]=pw[c]-p->a[c]; put(i,j,cd+dz,nv,p,loc,t); } } }
    else if(p->t<1.5f){ // ellipsoid: m = inverse axes (world) scaled, |M (x-a)| = 1
      float R=p->ra; int x0=(int)floorf(a[0]+ox-R),x1=(int)(a[0]+ox+R)+1,y0=(int)floorf(a[1]+oy-R),y1=(int)(a[1]+oy+R)+1; float dv[3]={0,0,1},dw[3],D[3]; v2w(dv,dw);
      for(int c=0;c<3;c++) D[c]=p->m[c*3]*dw[0]+p->m[c*3+1]*dw[1]+p->m[c*3+2]*dw[2]; float dd=D[0]*D[0]+D[1]*D[1]+D[2]*D[2];
      for(int j=y0;j<=y1;j++) for(int i=x0;i<=x1;i++){ if(i<0||j<0||i>=w||j>=h) continue; float pv[3]={i+0.5f-ox-a[0],j+0.5f-oy-a[1],0},pw[3],O[3]; v2w(pv,pw); for(int c=0;c<3;c++) O[c]=p->m[c*3]*pw[0]+p->m[c*3+1]*pw[1]+p->m[c*3+2]*pw[2];
        float od=O[0]*D[0]+O[1]*D[1]+O[2]*D[2], oo=O[0]*O[0]+O[1]*O[1]+O[2]*O[2]-1, dis=od*od-dd*oo; if(dis<0) continue; float t=(-od+sqrtf(dis))/dd, u[3],nw[3],nv[3],loc[3]; for(int c=0;c<3;c++) u[c]=O[c]+t*D[c];
        for(int c=0;c<3;c++) nw[c]=p->m[c]*u[0]+p->m[3+c]*u[1]+p->m[6+c]*u[2]; float l=sqrtf(nw[0]*nw[0]+nw[1]*nw[1]+nw[2]*nw[2]); for(int c=0;c<3;c++){nw[c]/=l;loc[c]=pw[c]+t*dw[c];} w2v(nw,nv); put(i,j,a[2]+t,nv,p,loc,0.5f+0.5f*u[0]); } }
    else { float c[3]; w2v(p->c,c); float e1[3]={b[0]-a[0],b[1]-a[1],b[2]-a[2]},e2[3]={c[0]-a[0],c[1]-a[1],c[2]-a[2]}; float nv[3]={e1[1]*e2[2]-e1[2]*e2[1],e1[2]*e2[0]-e1[0]*e2[2],e1[0]*e2[1]-e1[1]*e2[0]}; float l=sqrtf(nv[0]*nv[0]+nv[1]*nv[1]+nv[2]*nv[2]); if(l<1e-6f) continue; if(nv[2]<0) l=-l; for(int k=0;k<3;k++) nv[k]/=l;
      float ar=e1[0]*e2[1]-e1[1]*e2[0]; float mnx=fminf(a[0],fminf(b[0],c[0])),mxx=fmaxf(a[0],fmaxf(b[0],c[0])),mny=fminf(a[1],fminf(b[1],c[1])),mxy=fmaxf(a[1],fmaxf(b[1],c[1])); if(fabsf(ar)<0.6f) continue;
      for(int j=(int)floorf(mny+oy);j<=mxy+oy;j++) for(int i=(int)floorf(mnx+ox);i<=mxx+ox;i++){ if(i<0||j<0||i>=w||j>=h) continue; float x=i+0.5f-ox-a[0],y=j+0.5f-oy-a[1]; float u=(x*e2[1]-y*e2[0])/ar, v=(e1[0]*y-e1[1]*x)/ar; float ep=-0.06f; if(u<ep||v<ep||u+v>1-ep) continue; float d=a[2]+u*e1[2]+v*e2[2]; float loc[3]={u*20,v*20,0}; put(i,j,d,nv,p,loc,u+v); } } } }
