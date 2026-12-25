"""Use the supplied Infernum moon as an albedo map on the backlit sphere."""
import numpy as np
import base64
import struct
import zlib


def ridge_sprite(pixels,w,h,ox,oy):
    """Only the outer barb on each side can catch the light. Never light a joint."""
    mask=np.frombuffer(pixels,np.uint8).reshape(h,w,4)[:,:,3]>96
    edge=np.zeros((2,h,w,4),np.uint8)
    for side in (0,1):
        shape=mask[:,::-1] if side else mask
        # The first opaque pixel per scanline forms a one-pixel edge.
        rows=np.flatnonzero(shape[:,:w//4].any(axis=1))
        x=shape[rows].argmax(axis=1)
        edge[side,rows,w-1-x if side else x]=255
    payload=base64.b64encode(zlib.compress(edge.tobytes(),9)).decode('ascii')
    return f'ridge:DevourerOfGods_Texture({w},{h},{ox},{oy},2,"{payload}")'

def lunar_sprite(data):
    version,w,h=struct.unpack_from('<III',data)
    if (version,w,h)!=(1,960,936) or len(data)!=12+w*h*4:
        raise ValueError('Unexpected TheMoon.rawimg in the supplied Infernum archive')
    # Use the interior of the sphere, without the original drop shadow.
    raw=np.frombuffer(data, np.uint8, offset=12).reshape(h,w,4)
    field=raw[56:872,74:890,0].reshape(204,4,204,4).mean(axis=(1,3))/255.
    y,x=(np.indices((204,204),dtype=float)-101.5)/101.5
    r=np.hypot(x,y)
    z=np.sqrt(np.maximum(0.,1.-r*r))
    # Split complementary violet earthshine and cold reflected starlight.
    inc=.67*x-.61*y-.39*z
    sky=np.clip(.48+.55*x+.50*y,0,1)
    lit=np.clip(inc+.115,0,1)
    lit=np.round(11*lit)/11
    reflect=np.round(13*field)/13
    night=np.array([18.,21.,50.])+np.array([25.,24.,52.])*reflect[:,:,None]
    ice=np.array([166.,220.,255.])
    lavender=np.array([164.,119.,247.])
    light=ice+(lavender-ice)*sky[:,:,None]
    limb=np.exp(-np.maximum(1-r,0)*51)
    day=(.43+.78*reflect)*lit**.64
    amount=day+.091*reflect+limb*(.24+.52*np.maximum(inc,0))
    rgb=night+light*amount[:,:,None]
    core=(r>.986)&(inc>.24)
    rgb[core]=.52*rgb[core]+.48*np.array([240.,251.,255.])
    raw=np.zeros((204,204,4),dtype=np.uint8)
    raw[:,:,:3]=np.minimum(255,np.round(rgb/4)*4)
    raw[:,:,3]=255*(r<=1)
    raw[r>1]=0
    payload=base64.b64encode(zlib.compress(raw.tobytes(),9)).decode('ascii')
    return f'lunar:DevourerOfGods_Texture(204,204,102,102,1,"{payload}")'
