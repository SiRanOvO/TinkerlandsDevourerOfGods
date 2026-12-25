"""Eclipse shot. One arclength-sampled spine moves from behind the moon
into the foreground. The camera no longer rides individual plates."""
import json
import numpy as np

JOINTS = 75
FOCAL = 416.
PITCH = 51.
MOON_Z = 1620.

# Position on the reference frame and perspective magnification. The
# crossover in depth occurs to the left, beyond the disc's limb.
GUIDES = [
    (1650,335,.144),(985,241,.154),(702,189,.164),(576,145,.183),
    (471,126,.196),(340,110,.204),(243,78,.214),(159,83,.237),
    (102,135,.28),(92,206,.34),(153,262,.43),(239,239,.619),
    (343,163,.94),(481,110,1.33),(676,92,1.67),(934,146,1.82),
    (1600,169,1.62)
]


def spline(anchors):
    edges=np.diff(anchors, axis=0)
    v=edges/np.linalg.norm(edges,axis=1)[:,None]
    tangent=np.vstack((v[0],(v[:-1]+v[1:])*.5,v[-1]))
    u=np.linspace(0,1,96,endpoint=False)[:,None]
    spans=[]
    for j,(a,b) in enumerate(zip(anchors,anchors[1:])):
        va,vb=tangent[j:j+2]*np.linalg.norm(b-a)
        spans.append(a+(b-a)*u*u*(3-2*u)+u*(1-u)*((1-u)*va-u*vb))
    return np.vstack((*spans,anchors[-1]))


def arc(points):
    return np.r_[0,np.linalg.norm(np.diff(points,axis=0),axis=1).cumsum()]


def track():
    guides=np.asarray(GUIDES)
    vectors=np.column_stack((guides[:,:2]-[320,180],np.full(len(guides),FOCAL)))
    route=spline(vectors/guides[:,2,None])
    length=arc(route)
    start=length[3*96]
    lag=np.r_[0,np.arange(JOINTS-2)+1.36,JOINTS-0.45]*PITCH
    finish=length[15*96]+lag[-1]
    spans=[]
    for t in np.linspace(0,1,73):
        # The turn banks gradually. Give the tail the same path length
        # as the crown, allowing only a slow lateral drift of the flight.
        phase=length/PITCH*.079-t*6.3
        path=route.copy()
        path[:,1]+=np.sin(phase)*np.minimum(route[:,2]*.073,88)
        path[:,0]+=np.cos(phase*.76)*np.minimum(route[:,2]*.05,73)
        slide=np.clip((t-.398)/.585,0.,1.)
        near=np.clip((1150-path[:,2])/800,0,1)
        path[:,1]+=near*(36*np.sin(slide*5.8-1.97)+5)
        # A different angular velocity for distant and near lengths.
        roll=near*(.09+.48*slide)*np.sin(slide*2.93-.38)
        cs,sn=np.cos(roll),np.sin(roll)
        path[:,:2]=np.column_stack((path[:,0]*cs-path[:,1]*sn,
                                   path[:,0]*sn+path[:,1]*cs))
        s=arc(path)
        progress=t+.51*(.5-t)*np.exp(-((t-.5)/.128)**2)
        at=start+(finish-start)*progress-lag
        # By the last frames only the tail is visible. Continue the rest
        # along the exit tangent so offscreen joints retain their spacing.
        beyond=max(0,at[0]-s[-1])
        if beyond:
            tangent=(path[-1]-path[-2])/(s[-1]-s[-2])
            path=np.vstack((path,path[-1]+tangent*beyond))
            s=np.append(s,at[0])
        xyz=np.column_stack([np.interp(at,s,col) for col in path.T])
        k=FOCAL/xyz[:,2]
        pixels=xyz[:,:2]*k[:,None]
        tangent=-np.gradient(pixels,axis=0)
        angle=np.arctan2(-tangent[:,1],tangent[:,0])
        spans.append(np.column_stack((pixels,k,angle)))
    frames=np.array(spans)
    frames[:,:,3]=np.degrees(np.unwrap(frames[:,:,3],axis=0))-90.
    return frames


def flight_path():
    return json.dumps(json.dumps(track().round(3).tolist(),separators=(',',':')))
