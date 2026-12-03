"""Small, source-pose-relative deformation fields. No replacement geometry."""
import numpy as np

def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1)
 return t*t*(3-2*t)

def fields(v):
 x,y,z=v.T
 pivot=np.array([-.13,-.18,1.51])
 r=np.linalg.norm((v-pivot)/[.17,.20,.18],axis=1)
 # The whole scalp/face safety ellipsoid remains pinned. Lower hair fades
 # out before the collar; rear hanging curls can move above the shoulders.
 above=smooth(1.34,1.48,z)
 rear=smooth(-.02,.10,y)*smooth(1.28,1.38,z)
 hair=smooth(1.25,2.8,r)*np.maximum(above,rear)
 breath=np.zeros_like(v)
 chest=np.exp(-((z-1.17)/.16)**2)*(1-smooth(.18,.39,np.abs(x+.12)))
 chest*=1-smooth(.16,.35,np.abs(y+.16))
 chest*=smooth(.94,1.02,z)*(1-smooth(1.29,1.39,z))
 breath[:,0]=.04*(x+.12)*chest
 breath[:,1]=.05*(y+.16)*chest
 # Move the entire neck/head/hair together, smoothly rising from the torso.
 breath[:,2]=.006*smooth(.94,1.35,z)
 modes=[]
 for weight in [.7*hair,.3*hair*hair]:
  for axis in np.eye(3):
   modes.append(.06*np.cross(axis,v-pivot)*weight[:,None])
 return breath,modes,hair,chest,r
