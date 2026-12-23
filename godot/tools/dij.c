#include <stdlib.h>
#include <math.h>
typedef struct{float d;int i;}N;static N*h;static int n;
static void push(float d,int i){int c=n++;while(c&&h[(c-1)/2].d>d){h[c]=h[(c-1)/2];c=(c-1)/2;}h[c].d=d;h[c].i=i;}
static N pop(){N r=h[0],l=h[--n];int c=0;for(;;){int k=2*c+1;if(k>=n)break;if(k+1<n&&h[k+1].d<h[k].d)k++;if(h[k].d>=l.d)break;h[c]=h[k];c=k;}h[c]=l;return r;}
/* 4-way; stairs (F>0) may only be climbed north-south */
int dij(const float*c,const unsigned char*F,int W,int H,int s,int g,int*out){float*D=malloc(4L*W*H);int*P=malloc(4L*W*H);h=malloc(sizeof(N)*4L*W*H+64);n=0;for(long i=0;i<(long)W*H;i++){D[i]=1e18;P[i]=-1;}D[s]=0;push(0,s);int ok=0;
while(n){N q=pop();if(q.d>D[q.i])continue;if(q.i==g){ok=1;break;}int y=q.i/W,x=q.i%W;for(int k=0;k<4;k++){int dx=k==0?1:k==1?-1:0,dy=k==2?1:k==3?-1:0,X=x+dx,Y=y+dy;if(X<2||Y<2||X>=W-2||Y>=H-2)continue;int j=Y*W+X;if(c[j]>1e8)continue;if(dx&&(F[q.i]||F[j]))continue;float d=q.d+c[j];if(d<D[j]){D[j]=d;P[j]=q.i;push(d,j);}}}
int m=0;if(ok)for(int i=g;i>=0;i=P[i])out[m++]=i;free(D);free(P);free(h);return m;}
