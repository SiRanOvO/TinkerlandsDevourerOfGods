"""Small, native-pixel light profiles for the local encounter."""
import base64
import zlib
import numpy as np


def rgba(name, pixels, x, y):
    n, h, w, _ = pixels.shape
    raw = pixels.clip(0, 255).round().astype('uint8').tobytes()
    encoded = base64.b64encode(zlib.compress(raw, 9)).decode('ascii')
    return f'{name}:DevourerOfGods_Texture({w},{h},{x},{y},{n},"{encoded}")'


def reality_slice():
    """One double-ended cut. Width and screen echoes are driven by the game."""
    y, x = np.mgrid[:96, :1536] + .5
    x -= 768
    y -= 48
    u = np.abs(x) / 768
    edge = 24 * (1 - u**1.22)
    d = np.abs(y) - edge
    # Cold stars and broken violet filaments, stationary against the lips.
    rng = np.random.default_rng(175)
    grit = rng.random(x.shape)
    w = y + 4 * np.sin(x / 53) + 2 * np.sin(x / 13)
    cloud = (.46 + .34 * np.cos(x / 37 + w / 7) + .2 * np.sin(x / 11 - w / 5))
    haze = np.exp(-((w - 5 * np.sin(x / 24)) / 7)**2)
    dust = (grit > .987) * (grit**21) * np.clip(-d / 5, 0, 1)
    light = .48 * cloud * haze + .86 * dust
    ink = np.array([10, 4, 26]) + light[..., None]*[118, 117, 238]
    veins = np.exp(-np.abs(d + 4.5 + cloud * 2) / 1.8)
    ink += (veins * (.4 + .6 * cloud))[..., None] * [105, 42, 135]
    rim = np.where((y > 0)[..., None], [255, 153, 220], [148, 188, 255])
    white = np.exp(-(d / 1.58)**4)
    halo = np.exp(-np.maximum(0, d-2.3) / 4.8)
    color = np.where((d < -2.8)[..., None], ink, rim)
    color += white[..., None] * (np.array([255, 255, 255]) - color)
    alpha = np.where(d < 2, 1., .54 * halo + .46 * np.clip(3-d,0,1))
    alpha *= np.clip((1-u)*55, 0, 1)
    return rgba("tear", np.dstack((color, alpha * 255))[None], 768, 48)


def smear():
    # Right-hand edge is the attachment point. Keep colour straight even
    # at zero alpha so bilinear filtering cannot leave a dark cut.
    y,x = np.mgrid[:24,:96] + .5
    u=x/96
    w=.36+7.7*u**1.6
    d=abs(y-12)/w
    a=(.73*np.exp(-2.85*d*d)+.29*np.exp(-18*d*d))*u**.78
    return rgba('plume',np.stack((np.ones_like(a),)*3+(a,),axis=-1)[None]*255,96,12)


def stargate():
    # Two chipped lips surround an open throat. Animate light running
    # through a fixed silhouette so the eye does not wobble while aiming.
    y,x = np.mgrid[-42:42,-36:36]+.5
    v=y/33
    u=x/16
    r=np.hypot(u,v)
    a=np.arctan2(v,u)
    b=abs(v)
    edge=r+.085*np.sin(4*a)+.035*np.sin(8*a)+.027*np.sin(12*a)
    edge+=.038*np.round(np.sin(y*.48+np.sign(x)*1.8))
    mask=edge<1.08
    frames=[]
    for phase in np.arange(12)*(np.pi/6):
        pix=np.zeros((*x.shape,4))
        rgb=pix[:,:,:3]
        swirl=.5+.5*np.sin(3*a+phase+11*r)
        side=(x<0)
        side=np.logical_xor(side,y>12)
        rim=np.where(side[:,:,None],(67.,229.,255.),(210.,119.,255.))
        blue=np.array([52.,46.,162.])
        bg=np.array([6.,4.,31.])
        value=.12+.76*swirl*r**2
        rgb[:]=bg+blue*np.floor(value*7)[:,:,None]/7
        rgb[edge<.55]=np.array([8,3,34])
        filaments=(edge>.59)&(swirl>.91)
        rgb[filaments]=.56*rim[filaments]
        rgb[edge>.91]=[22,8,51]
        cut=(edge>.82)&(edge<.99)
        energy=.74+.26*np.cos(phase-2*a)
        rgb[cut]=(rim*energy[:,:,None])[cut]
        flash=(edge>.86)&(edge<.94)&(energy>.77)
        rgb[flash]=.36*rim[flash]+.64*255
        pix[:,:,3]=255*mask
        # Narrow crystal tips stretch in the local tangent, not toward
        # the player. Their high points stay on the same pixel grid.
        for sign in (-1,1):
            tip=(np.abs(x+sign*2)<(40-b*33)*.48)&(sign*y>=28)&(sign*y<40)
            rgb[tip]=[124,238,255] if sign>0 else [230,143,255]
            pix[tip,3]=255
        pix[~(pix[:,:,3]>0),:3]=0
        frames.append(pix)
    return rgba('littleGate',np.array(frames),36,42)


def matter():
    # Periodic, posterised fog. Two independently moving layers sample
    # the same field in the game, so it is not a camera-sized still.
    y,x=np.mgrid[:320,:576]
    rng=np.random.default_rng(27515571)
    def noise(xx,yy,w,h):
        base=rng.random((h,w))
        xi,yi=xx.astype(int),yy.astype(int)
        tx=xx-xi
        ty=yy-yi
        tx*=tx*(3-2*tx)
        ty*=ty*(3-2*ty)
        return ((1-ty)*((1-tx)*base[yi%h,xi%w]+tx*base[yi%h,(xi+1)%w])+
                ty*((1-tx)*base[(yi+1)%h,xi%w]+tx*base[(yi+1)%h,(xi+1)%w]))
    u=x/576;v=y/320
    warp=noise(3*u,5*v,3,5)
    a=u+.065*warp
    b=v+.08*warp
    total=np.zeros(x.shape)
    for i in range(6):
        w,h=4<<i,6<<i
        total+=noise(w*a,h*b,w,h)*(.51**i)
    bright=np.round(np.maximum(0,(total-.61)*1.16)**1.75*48)/48
    cloud=np.ones((*bright.shape,4))
    cloud[:,:,3]=bright
    return rgba('darkMatter',cloud[None]*255,0,0)

def ruptured_sky():
    # Polar fault lines rooted in a broken annulus. A few long branches
    # carry the fracture outward. The camera-facing centre stays open.
    y,x=np.mgrid[-288:288,-288:288]+.5
    x=x/111
    y=y/111
    r=np.hypot(x,y)
    a=np.arctan2(y,x)
    rng=np.random.default_rng(226)
    def band(count):
        values=rng.uniform(-1,1,count)
        t=(a/(np.pi*2)+.5)*count
        return np.interp(t,np.arange(count+1),np.r_[values,values[0]])
    stone=.055*band(20)+.060*band(52)+.050*band(114)+.024*band(295)
    outside=.95+stone
    # Warp rays by different amounts at different radii, leaving fissures
    # that bend, run together, fork, and finally taper down to one pixel.
    s=np.maximum(0,r-.84)
    twist=.033*np.sin(5*a+6*s)+.018*np.sin(19*a-11*s)+.012*np.sin(46*a+4*s)
    rays=a+twist
    web=np.zeros_like(r)
    rim=.75+stone*.46
    for i in range(21):
        heading=(i+rng.uniform(-.42,.42))*2*np.pi/21-np.pi
        width=rng.uniform(.056,.154)
        span=rng.uniform(.53,1.65)
        tangent=rays-heading+np.sin(6*s+i)*.023
        scale=(.036+np.clip(1-s/span,0,1)**2.35)*width
        path=np.maximum(0,1-np.abs(tangent)/(scale+.001))
        fork=np.abs(tangent+.11*np.maximum(0,s-.24)*(-1 if i%2 else 1))
        split=np.maximum(0,1-fork/(.32*scale+.002))
        web=np.maximum(web,np.maximum(path,split)*np.clip((2.58-r)*3,0,1))
    t=(a+r*3.3)
    waves=(.74+.18*np.sin(15*t-40*r)+.13*np.sin(49*a-7*r)+.11*np.sin(86*r+16*stone))
    waves+=.19*band(29)+.09*band(176)
    shell=np.exp(-((r-1.13-stone)/.33)**2)*waves
    fringe=np.exp(-((r-1.09-stone)/.54)**2)*(.34+.27*np.sin(19*r+13*a+twist*13)**2)
    halo=np.maximum(shell+.29*fringe,0)
    alpha=np.minimum(1,halo*2.2+fringe*.45)
    rgb=np.array([75,19,169])+halo[:,:,None]**1.65*[210,245,198]
    inner=np.clip(1-np.abs(r-rim)/.12,0,1)
    rgb+=inner[:,:,None]*[66,29,76]
    edge=(r>rim)&(r<outside)
    dark=(web>.17)&(r>outside-.19)
    rgb[edge|dark]=[10,3,28]
    alpha[edge|dark]=1
    filigree=(web>.025)&(web<=.17)&(r>outside)
    rgb[filigree]=[157,85,240]
    alpha[filigree]=.83
    alpha*=np.clip((2.54-r)*3.2,0,1)
    alpha*=np.clip((r-.38)*4,0,1)
    return rgba('rupture',np.dstack((rgb,255*alpha))[None],288,288)

def charge_star():
    # A stationary white body and four long diffraction spikes. The
    # fractured fringe is narrower than the core, even at peak power.
    y,x=np.mgrid[-108:108,-108:108]+.5
    r=np.hypot(x,y)
    a=np.arctan2(y,x)
    radius=25.6+2.3*np.sin(17*a)+2.4*np.sin(9*a)+1.3*np.sin(53*a)
    glow=np.exp(-((r-22)/18)**2)
    border=radius+.55*np.cos(r*5-3*a)
    centre=np.clip((border-r)*.64,0,1)
    thorn=np.maximum(0,np.cos(15*a+.6*np.sin(a*8)))**5
    rays=thorn*np.exp(-np.maximum(0,r-25)/9)
    cross=np.exp(-np.abs(np.minimum(abs(x),abs(y)))*(.25+.006*r))
    cross*=np.clip((104-r)/40,0,1)
    blade=np.exp(-np.abs(np.minimum(abs(x+y),abs(y-x)))*.72)*np.clip((65-r)/28,0,1)
    light=.35*glow+rays+.9*cross+.52*blade
    rim=np.maximum(0,np.sin(r*1.17+3*np.sin(a*9+2*r/11)))
    light+=.34*rim**6*np.exp(-((r-28)/7)**2)
    rgb=np.ones((*r.shape,3))*[.80,.57,1.]
    rgb+=(centre+cross+blade)[:,:,None]*[.3,.48,0]
    # Thin interlacing splinters run along chords through the luminous
    # plasma. Outside the core each needle ends at a different radius.
    mesh=np.zeros_like(r)
    for i in range(11):
        b=np.pi*i/11+.04*np.cos(i*7)
        n=x*np.cos(b)+y*np.sin(b)
        z=y*np.cos(b)-x*np.sin(b)
        l=(.28+.34*np.cos(b*7)**2)
        deform=.42*np.sin(z*.57+i)+.74*np.cos(z*.21-i)
        d=abs(abs(n+deform)-20-2*np.sin(i*17))
        fringe=np.exp(-d*d*l)+.44*np.exp(-d**2*.076)
        mesh+=fringe*np.clip((66-abs(z))/40,0,1)
    # Retain small violet facets against the almost white centre.
    grain=(np.sin(6*a+.14*r)+np.cos(5*a-.13*r))**2
    facets=np.clip((grain-3.06)*2,0,1)*np.clip((r-11)/7,0,1)
    rgb[:,:,1]*=1-.91*facets
    rgb[:,:,0]*=1-.34*facets
    alpha=np.maximum(light,centre)+mesh*.39
    return rgba('chargeStar',np.dstack((rgb,alpha))[None]*255,108,108)


def pressure_wave():
    # Broad grey smoke with torn ridges. Mostly transparent at the
    # centre so that an expanding wave never fills the open throat.
    y,x=np.mgrid[-144:144,-144:144]+.5
    r=np.hypot(x,y)
    a=np.arctan2(y,x)
    edge=93+6*np.sin(a*7)+4*np.sin(a*4)+3*np.sin(19*a)+1.4*np.cos(42*a)
    depth=r-edge
    comb=np.sin(depth*.26+1.7*np.cos(a*22)+.5*np.sin(49*a))
    streak=np.cos(17*a+.045*r+.72*np.sin(29*a))**2
    haze=np.exp(-(depth/15)**2)*(.22+.5*streak+.17*comb)
    fine=np.exp(-((depth-6)/2.2)**2)*(.31+.3*comb)
    flow=np.exp(-((depth+10)/21)**2)*np.clip(1-(depth-1)/35,0,1)
    alpha=(haze+fine+.14*flow)*np.clip((140-r)/13,0,1)
    return rgba('pressureWave',np.dstack((np.ones((*x.shape,3)),alpha))[None]*255,144,144)

def rimlight(name, raw, w, h):
    # Inner contour of the original alpha mask. Preserve the teeth, the
    # cheek notches and the gaps between spines at the original resolution.
    source=np.frombuffer(raw,np.uint8).reshape(h,w,4).astype(float)/255
    alpha=source[:,:,3]
    inside=alpha>.22
    def erode(a,step):
        return a & np.roll(a,step,0) & np.roll(a,-step,0) & np.roll(a,step,1) & np.roll(a,-step,1)
    inner=erode(erode(inside,1),2)
    deep=erode(erode(inner,3),3)
    edge=np.where(inner,np.where(deep,.04,.40),1.)
    light=source[:,:,2]**.7
    glow=alpha*np.clip(edge+.36*light,0,1)
    rgb=np.ones((h,w,3))*[.23,.79,1.]
    rgb+=edge[:,:,None]*[.62,.23,0]
    return rgba(name+'Rim',np.dstack((rgb,glow))[None]*255,w//2,h//2)
