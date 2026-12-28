"""NumPy float32, fixed horizontal surfaces, takeoff and landing on the same plane."""
import numpy as np
f=np.float32
for k in (450,490,493,494):
    lower,upper,over,tie,n=1,-1,0,0,0
    for a in range(-16384,16325,1024):
        r=np.arange(64*a,64*min(16325,a+1024),dtype=f)/f(64)+f(.03125)
        z=r+f(k/1000)
        for i in range(74):
            z+=f(293.9933776855469-8*i)*f(.01)
        d=z-r-f(1.96875)
        lower=min(lower,d.min());upper=max(upper,d.max())
        over+=int((d>0).sum());tie+=int((d==0).sum());n+=len(d)
    print(k,'samples',n,'excess_min',lower,'excess_max',upper,'over',over,'equal',tie)
