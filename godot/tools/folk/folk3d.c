// Little people in the round: every garment is a tapered, flattened solid; each is ray-marched on its own into a
// shared depth buffer, then the 5x picture is boiled down to hard pixels (majority material, 5 tones, dark rim).
// Index image: 0 clear, 1 rim, 2 + mat*5 + tone, 90.. stamps (eyes, lips...).
#include <math.h>
#include <string.h>
#include <stdlib.h>
#define S 5
#define NP 40
typedef struct { float x,y,z; } V;
// prim: 0 type(0 round cone,1 capped cone,2 box) 1 mat 2 mat2 3 pat 4..6 origin 7..15 M (columns x,y,z) 16 L/hy 17 ra/hx 18 rb/hz
// 19 round/2nd 20 foldN 21 foldAmp 22 foldPh 23 p1 24 p2 25 t0 26 t1 27 tmat 28 u0 29 u1 30 umat 31 group 32 bias 33 cut(z>) 34 cutY 35 shade
static inline float clampf(float a,float l,float h){return a<l?l:a>h?h:a;}
static float sdf(const float*P,float x,float y,float z){
  int t=(int)P[0]; float L=P[16];
  if(t==2){ float dx=fabsf(x)-P[17]+P[19],dy=fabsf(y)-L+P[19],dz=fabsf(z)-P[18]+P[19];
    float ax=dx>0?dx:0,ay=dy>0?dy:0,az=dz>0?dz:0; float m=dx>dy?dx:dy; m=m>dz?m:dz; return sqrtf(ax*ax+ay*ay+az*az)+(m<0?m:0)-P[19]; }
  float r=sqrtf(x*x+z*z);
  float ra=P[17],rb=P[18];
  if(P[21]!=0){ float h=L>0?clampf(y/L,0,1):0.5f; float a=atan2f(x,z); float w=P[21]*h*(0.62f*sinf(a*P[20]+P[22])+0.38f*sinf(a*(P[20]*2-1)+1.7f+P[22]*0.6f)); ra+=w; rb+=w; }
  if(t==1){ float h=clampf(y/L,0,1); float rr=ra+(rb-ra)*h; float k=1.0f/sqrtf(1+(rb-ra)*(rb-ra)/(L*L));
    float d=(r-rr)*k; float dy=y<0?-y:y>L?y-L:-fminf(y,L-y);
    if(d>0&&dy>0) return sqrtf(d*d+dy*dy)-P[19]; return (d>dy?d:dy)-P[19]; }
  if(L<1e-3f) return sqrtf(r*r+y*y)-ra;
  float b=(ra-rb)/L; if(b>0.98f)b=0.98f; if(b<-0.98f)b=-0.98f; float a=sqrtf(1-b*b); float k=-r*b+y*a;
  if(k<0) return sqrtf(r*r+y*y)-ra; if(k>a*L) return sqrtf(r*r+(y-L)*(y-L))-rb; return r*a+y*b-ra;
}
static float lx=-0.34f,ly=0.70f,lz=0.62f;
void light(float a,float b,float d){lx=a;ly=b;lz=d;}
static int inv3(const float*m,float*o){ // m columns
  float a=m[0],b=m[3],c=m[6],d=m[1],e=m[4],f=m[7],g=m[2],h=m[5],i=m[8];
  float D=a*(e*i-f*h)-b*(d*i-f*g)+c*(d*h-e*g); if(fabsf(D)<1e-9f) return 0; D=1/D;
  o[0]=(e*i-f*h)*D;o[1]=(c*h-b*i)*D;o[2]=(b*f-c*e)*D; o[3]=(f*g-d*i)*D;o[4]=(a*i-c*g)*D;o[5]=(c*d-a*f)*D; o[6]=(d*h-e*g)*D;o[7]=(b*g-a*h)*D;o[8]=(a*e-b*d)*D; return 1; }
// prims are already in view space: x right, y up, z to the eye
int render(const float*pr,int n,int W,int H,float cx,float feet,const float*st,int ns,unsigned char*out){
  int w=W*S,h=H*S; int N=w*h;
  float*zb=malloc(N*4),*tn=malloc(N*4); unsigned char*mt=malloc(N); short*gr=malloc(N*2);
  for(int i=0;i<N;i++){zb[i]=-1e9;mt[i]=255;tn[i]=0;gr[i]=-1;}
  for(int q=0;q<n;q++){ const float*P=pr+q*NP; float I[9]; if(!inv3(P+7,I)) continue;
    float R=fmaxf(P[17],P[18])+fabsf(P[21])+P[19]; if((int)P[0]==2) R=sqrtf(P[17]*P[17]+P[16]*P[16]+P[18]*P[18]);
    float nx=sqrtf(P[7]*P[7]+P[8]*P[8]+P[9]*P[9]),nz=sqrtf(P[13]*P[13]+P[14]*P[14]+P[15]*P[15]); float ny=sqrtf(P[10]*P[10]+P[11]*P[11]+P[12]*P[12]);
    float RR=R*fmaxf(fmaxf(nx,nz),(int)P[0]==1?0.01f:ny); float L=(int)P[0]==2?0:P[16];
    float ax=P[4],ay=P[5],az=P[6],bx=ax+P[10]*L,by=ay+P[11]*L,bz=az+P[12]*L;
    float x0=fminf(ax,bx)-RR,x1=fmaxf(ax,bx)+RR,y0=fminf(ay,by)-RR,y1=fmaxf(ay,by)+RR,z0=fminf(az,bz)-RR,z1=fmaxf(az,bz)+RR;
    int px0=(int)floorf((x0+cx)*S),px1=(int)ceilf((x1+cx)*S),py0=(int)floorf((feet-y1)*S),py1=(int)ceilf((feet-y0)*S);
    if(px0<0)px0=0; if(py0<0)py0=0; if(px1>w-1)px1=w-1; if(py1>h-1)py1=h-1;
    float dx=-I[2],dy=-I[5],dz=-I[8]; float dl=sqrtf(dx*dx+dy*dy+dz*dz); float stp=(P[21]!=0||(int)P[0]==1)?0.72f:0.96f;
    for(int py=py0;py<=py1;py++)for(int px=px0;px<=px1;px++){
      float X=(px+0.5f)/S-cx-ax,Y=feet-(py+0.5f)/S-ay; float Z=z1-az;
      float qx=I[0]*X+I[1]*Y+I[2]*Z,qy=I[3]*X+I[4]*Y+I[5]*Z,qz=I[6]*X+I[7]*Y+I[8]*Z;
      float t=0,tmax=z1-z0+0.5f; int hit=0;
      for(int k=0;k<48;k++){ float d=sdf(P,qx+dx*t,qy+dy*t,qz+dz*t); if(d<0.02f){hit=1;break;} t+=d/dl*stp; if(t>tmax)break; }
      if(!hit) continue;
      float zz=z1-t+P[32]; int id=py*w+px; if(zz<=zb[id]) continue;
      float x=qx+dx*t,y=qy+dy*t,z=qz+dz*t;
      if(P[33]>-90 && z>P[33] && y<P[34]) continue;      // an opening in front (hoods, helms, coats)
      const float e=0.05f; float gx=sdf(P,x+e,y,z)-sdf(P,x-e,y,z),gy=sdf(P,x,y+e,z)-sdf(P,x,y-e,z),gz=sdf(P,x,y,z+e)-sdf(P,x,y,z-e);
      float vx=I[0]*gx+I[3]*gy+I[6]*gz,vy=I[1]*gx+I[4]*gy+I[7]*gz,vz=I[2]*gx+I[5]*gy+I[8]*gz; float l=1/sqrtf(vx*vx+vy*vy+vz*vz+1e-12f); vx*=l;vy*=l;vz*=l;
      float df=vx*lx+vy*ly+vz*lz; float s=0.5f+0.5f*df; s+=P[35];
      int m=(int)P[1]; float hh=(int)P[0]==2?(y/P[16]*0.5f+0.5f):(P[16]>0?y/P[16]:0.5f+0.5f*y/(P[17]+1e-6f)); float an=atan2f(x,z);
      switch((int)P[3]){
        case 1: if(fmodf(y+100*P[23]+P[24],P[23])<P[23]*0.45f) m=(int)P[2]; break;                      // hoops
        case 2: { int a=((int)floorf(an*P[24]+50))&1,b=((int)floorf(y/P[23]+50))&1; if(a&&b) m=(int)P[2]; else if(a||b) s-=0.13f; } break; // tartan
        case 3: { float v=y-P[24]+x*P[23]; if(fabsf(v)<1.1f) m=(int)P[2]; } break;                  // a strap across the chest
        case 4: { float a=an*P[24],b=y/P[23]; int row=(int)floorf(b+50); float fa=a+(row&1)*0.5f; float u=fa-floorf(fa)-0.5f,v=b-floorf(b); s+=(v>0.55f?0.12f:-0.16f)-fabsf(u)*0.12f; } break; // scales / lamellae
        case 5: if(fabsf(x)<P[23]&&z>0) m=(int)P[2]; break;                                       // a panel down the front
        case 6: { float a=an*P[24]; if(a-floorf(a)<0.42f) m=(int)P[2]; } break;                      // vertical stripes
        case 7: { float a=an*P[24],b=y/P[23]; float u=a-floorf(a)-0.5f,v=b-floorf(b)-0.5f; if(fabsf(u)+fabsf(v)<0.32f) m=(int)P[2]; } break; // diamonds
        case 8: s+=0.16f*sinf(an*5+y*2.3f)*sinf(y*3.1f+an*3); break;                               // fur
        case 9: if(x*P[23]>0) m=(int)P[2]; break;                                                // halved colours
        case 10: { float v=sinf(an*3+0.5f)*0.5f+y/P[23]; v-=floorf(v); if(v<0.32f) m=(int)P[2]; } break; // jagged bands
      }
      if(P[26]>P[25]&&hh>=P[25]&&hh<=P[26]) m=(int)P[27];
      if(P[29]>P[28]&&hh>=P[28]&&hh<=P[29]) m=(int)P[30];
      zb[id]=zz; mt[id]=m; tn[id]=s; gr[id]=(short)P[31];
    } }
  // shadows thrown by what stands nearer the light, and dirt in the corners
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){ int i=y*w+x; if(mt[i]==255)continue; float sh=0;
    for(int k=1;k<=4;k++){ int xx=x+(int)(k*lx*1.3f*S),yy=y-(int)(k*0.80f*S); if(xx<0||yy<0)break; int j=yy*w+xx; if(mt[j]==255||gr[j]==gr[i])continue; float d=zb[j]-zb[i]; if(d>k*0.62f&&d<k*0.62f+7) {sh=(mt[i]==0)?0.09f:0.20f;break;} }
    tn[i]-=sh; }
  float*oz=malloc(W*H*4); short*og=malloc(W*H*2);
  memset(out,0,W*H);
  for(int y=0;y<H;y++)for(int x=0;x<W;x++){ int c[20]={0}; float ts[20]={0},zs[20]={0}; int g[20]; int tot=0;
    for(int j=0;j<S;j++)for(int i=0;i<S;i++){ int id=(y*S+j)*w+x*S+i; int m=mt[id]; if(m==255)continue; tot++; c[m]++; ts[m]+=tn[id]; zs[m]+=zb[id]; g[m]=gr[id]; }
    oz[y*W+x]=-1e9; og[y*W+x]=-1; if(tot*2<S*S-3) continue;
    int b=0; float bw=-1; for(int m=0;m<20;m++){ float wt=c[m]*((m==8||m==12||m==0)?1.35f:1.0f); if(wt>bw){bw=wt;b=m;} }
    float s=ts[b]/c[b]; int t=s<0.30f?0:s<0.50f?1:s<0.70f?2:s<0.88f?3:4;
    if(b==7||b==12||b==8) t=s<0.36f?0:s<0.55f?1:s<0.72f?2:s<0.84f?3:4;
    out[y*W+x]=2+b*5+t; oz[y*W+x]=zs[b]/c[b]; og[y*W+x]=g[b]; }
  // dark seams where one part passes in front of another
  unsigned char*cp=malloc(W*H); memcpy(cp,out,W*H);
  for(int y=0;y<H;y++)for(int x=0;x<W;x++){ int i=y*W+x; if(!cp[i])continue; int o4[4][2]={{1,0},{-1,0},{0,1},{0,-1}}; float mx=0;
    for(int k=0;k<4;k++){int X=x+o4[k][0],Y=y+o4[k][1]; if(X<0||Y<0||X>=W||Y>=H)continue; int j=Y*W+X; if(!cp[j]||og[j]==og[i])continue; float d=oz[j]-oz[i]; if(d>mx)mx=d;}
    int t=(cp[i]-2)%5; int b=cp[i]-2-t; if(mx>2.6f) t=0; else if(mx>1.3f) t=t>1?1:0; out[i]=2+b+t; }
  for(int k=0;k<ns;k++){ const float*q=st+k*5; int x=(int)floorf(q[0]+cx),y=(int)floorf(feet-q[1]); if(x<0||y<0||x>=W||y>=H)continue; int i=y*W+x;
    if(!cp[i]||oz[i]>q[2]+q[4])continue; out[i]=(unsigned char)q[3]; }
  memcpy(cp,out,W*H);
  for(int y=0;y<H;y++)for(int x=0;x<W;x++){ int i=y*W+x; if(cp[i])continue;
#define SOL(j) (cp[j]&&!(cp[j]>=77&&cp[j]<=81))
    if((x&&SOL(i-1))||(x<W-1&&SOL(i+1))||(y&&SOL(i-W))||(y<H-1&&SOL(i+W))) out[i]=1; }
  free(cp);free(oz);free(og);free(zb);free(tn);free(mt);free(gr); return 0; }
