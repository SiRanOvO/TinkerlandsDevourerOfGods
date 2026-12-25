"""Pixel-grid light profiles for the airborne token and its impact on the floor."""
import base64
import zlib

import numpy as np


def _ramp(value):
    t = np.clip(value,0.,1.)
    return t*t*(3.-2.*t)


def _paint(lo,hi,amount):
    return np.asarray(lo)+(np.asarray(hi)-np.asarray(lo))*amount[...,None]


def _sprite(name,color,opacity):
    h,w = opacity.shape
    rgba = np.empty((h,w,4),np.uint8)
    rgba[:,:,:3] = np.clip(5*np.rint(color/5),0,255)
    rgba[:,:,3] = 5*np.rint(51*np.clip(opacity,0,1))
    rgba[rgba[:,:,3]==0]=0
    raw = base64.b64encode(zlib.compress(rgba.tobytes(),9)).decode('ascii')
    return f'{name}:DevourerOfGods_Texture({w},{h},{w//2},{h//2},1,"{raw}")'


def column_textures():
    # A soft chromatic underpainting behind the original additive column.
    # Its edges remain coloured over pale stone without dimming the scene.
    x=np.abs(np.arange(160)-79.5)[None,:]
    halo=np.exp(-np.square(x/29))
    inner=np.exp(-np.square(x/13))
    color=_paint([91,52,204],[18,146,233],inner)
    opacity=(.36*halo+.48*inner)*_ramp((78-x)/22)
    yield _sprite('shaftAura',np.repeat(color,4,axis=0),np.repeat(opacity,4,axis=0))

    # Diffuse reflected light on the ground below the distant beacon.
    y,x=np.indices((76,192))
    x,y=x-96.,y-38.
    d=np.hypot(x,3.25*y)
    pool=np.exp(-np.square(d/46))
    edge=np.exp(-np.square(d/21))
    light=_paint([110,59,219],[44,208,246],pool)
    light=_paint(light,[209,251,255],edge)
    yield _sprite('landingLight',light,(.55*pool+.33*edge)*_ramp((94-d)/20))
