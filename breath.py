"""Bake the first-form flame at world-pixel resolution from the two supplied trail fields."""
from base64 import b64encode
from math import sin, tau, sqrt
from struct import unpack_from
from zlib import compress

# A single sprite pixel spans one world pixel. The brightest part centred at
# the origin matches the 18 px contact diameter. The surrounding flame is cold.
WIDTH, HEIGHT, FRAMES = 116, 50, 16
X, Y = 99, 25
PALETTE = (
    (0, 0, 0, 0), (22, 54, 111, 86), (24, 108, 183, 157),
    (16, 171, 224, 214), (32, 225, 247, 245), (83, 253, 255, 255),
    (149, 255, 255, 255), (211, 253, 255, 255), (252, 255, 255, 255),
)


def streak(sheet):
    version, width, height = unpack_from('<III', sheet)
    if (version, width, height) != (1, 256, 256) or len(sheet) != 12 + width*height*4:
        raise ValueError('Expected a 256 × 256 Calamity trail field')
    # The original shader reads luminance. Alpha is opaque even on black.
    return sheet[12::4]


def first_flame(outer, inner):
    """Point the flame along +X. Advect split tongues towards the tail."""
    shell, wick = streak(outer), streak(inner)
    rgba = bytearray()
    for frame in range(FRAMES):
        phase = tau*frame/FRAMES
        for y in range(HEIGHT):
            side = y-Y+.5
            for x in range(WIDTH):
                back = X-x-.5
                if back < -13:
                    rgba.extend(PALETTE[0])
                    continue
                t = (back+13)/112
                # A steep nose, wider shoulder and narrow, broken wake.
                radius = 18*sqrt(min(1, t/.18))*(1-t)**.62
                curl = sin(back*.125-phase)
                axis = side-t*(2.4*curl+1.3*sin(back*.23-2*phase))
                n = axis/max(1, radius)
                if abs(n)>2.15:
                    rgba.extend(PALETTE[0])
                    continue
                u = (int(back*2.45)-16*frame) % 256
                s = shell[max(0,min(255,round(128+56*n)))*256+u]/255
                w = wick[max(0,min(255,round(128+28*n)))*256+(255-u)]/255
                # Low-frequency forks define the silhouette. A fine streak
                # field breaks them into pixels without moving the impact core.
                fork = sin(10*abs(n)+back*.115-phase)+.54*sin(19*n-back*.17+phase)
                heat = (1.08-abs(n))*(1-.32*t)+t*(.52*fork-.37)
                heat += (.18+.86*t)*s+.24*w
                core = 1.6-1.6*((back/(13 if back<0 else 28))**2+(side/14)**2)
                intensity = max(heat,core,1.24-abs(n)*2.8-.82*t+.4*w)
                intensity -= .94*max(0,-back/13)**3
                intensity -= max(0,t-.71)*3.2
                index = min(8,max(0,int((intensity+.15)*6.6)))
                rgba.extend(PALETTE[index])
    data = b64encode(compress(rgba,9)).decode('ascii')
    return f'firstFlame:DevourerOfGods_Texture({WIDTH},{HEIGHT},{X},{Y},{FRAMES},"{data}")'
