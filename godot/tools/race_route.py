import numpy as np
from scipy.interpolate import CubicSpline
# centre line of the painted track (picture pixels), bottom straight going right, then up and round; third = half width
P=[(700,630,20),(850,619,26),(1000,597,27),(1100,583,27),(1200,572,27),(1300,555,29),(1400,529,33),(1490,493,34),(1572,440,30),(1616,375,29),(1615,318,32),(1580,270,28),(1510,242,18),(1400,238,18),(1250,230,17),(1100,222,14),(950,228,16),(850,231,17),(750,231,16),(650,234,19),(550,232,20),(450,243,20),(350,265,22),(265,297,27),(190,345,34),(142,410,38),(143,462,38),(180,515,33),(250,556,29),(350,586,26),(450,608,23),(560,624,20)]
P=np.array(P+[P[0]],float)
d=np.r_[0,np.cumsum(np.hypot(*np.diff(P[:,:2],axis=0).T))]
f=CubicSpline(d,P,bc_type='periodic'); L=d[-1]
def dense(step=4.0):
    s=np.linspace(0,L,8000,endpoint=False); q=f(s); g=np.r_[0,np.cumsum(np.hypot(*np.diff(np.r_[q[:,:2],q[:1,:2]],axis=0).T))]
    T=g[-1]; n=int(T/step); u=np.arange(n)*T/n
    x=np.interp(u,g,np.r_[q[:,0],q[0,0]]);y=np.interp(u,g,np.r_[q[:,1],q[0,1]]);w=np.interp(u,g,np.r_[q[:,2],q[0,2]])
    return np.c_[x,y,w],T
