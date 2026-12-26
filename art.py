"""Read only the supplied Calamity 2.2.4 RGBA sheets for a local test build."""
import base64
import json
from math import cos, sin, hypot
import os
from pathlib import Path
import struct
import subprocess
import zlib
from ritual import flight_frames, inventory_icon
from title_art import title_textures
from moon import lunar_sprite, ridge_sprite
from pillar import column_textures
from breath import first_flame
from rift_art import reality_slice, smear, stargate, matter, ruptured_sky, charge_star, pressure_wave, rimlight

# Workstation-specific source and tool paths stay outside the repository.
_file = Path(__file__).resolve().parent/'assets'/'local.json'
if _file.is_file():
    for _key, _value in json.loads(_file.read_text(encoding='utf-8')).items():
        if _key not in ('DOG_ASSET_DIR', 'DOG_MUSIC', 'DOG_FFMPEG', 'DOG_FNA'):
            raise ValueError(f'Unexpected local build input: {_key}')
        os.environ.setdefault(_key, _value)
REFERENCE = Path(os.environ.get('DOG_ASSET_DIR', Path(__file__).resolve().parents[1]/'Devourer'))
SOURCE = REFERENCE/'CalamityMod.tmod'
INFERNUM = REFERENCE/'InfernumMode.tmod'
PARTS = {
    'head': ('Head',53,60), 'jaw': ('Head_Jaw',27,48),
    'plate': ('Body',45,30), 'tail': ('Tail',41,38),
    'head2': ('Head_Jawless_P2',67,98), 'jaw2': ('Head_Jaw_P2',33,49),
    'plate2': ('Body_P2',57,44), 'tail2': ('Tail_P2',43,74),
}
EXTRAS = {
    'miniPlate': ('NPCs/DevourerofGods/DevourerofGodsBody_P2_Head_Boss',19,12),
    'crest1': ('NPCs/DevourerofGods/DevourerofGodsHead_Head_Boss',15,16),
    'miniTail': ('NPCs/DevourerofGods/DevourerofGodsTail_Head_Boss',15,15),
    'miniTail2': ('NPCs/DevourerofGods/DevourerofGodsTail_P2_Head_Boss',19,20),
    'voidSpiral': ('ExtraTextures/GreyscaleVortex',204,204),
    'dashJaw': ('NPCs/DevourerofGods/GodSlayerDashJaw',29,63),
    'flash': ('Particles/BrightFlash',105,105),
    'swipe': ('Particles/CircularSmear',78,78),
    'bow': ('Particles/VerticalSmear',78,78),
    'hoop': ('Particles/BloomRingAngled',122,122),
    'streak': ('Particles/FadeStreak',10,50),
    'glow': ('Particles/BloomCircle',100,100),
    'ring': ('Particles/SmallBloomRingLayered',48,48),
    'spark': ('Particles/GlowOrbParticle',36,36),
    'flare': ('Particles/Sparkle',16,16),
    'rayLight': ('Particles/BloomLineThick',980,8),
    'rayShade': ('Particles/LineThick',980,8),
    'spiral': ('ExtraTextures/GreyscaleGradients/VoronoiShapes',0,0),
    'riftStar': ('Projectiles/StarProj',36,36),
    'crest': ('NPCs/DevourerofGods/DevourerofGodsHead_P2_Head_Boss',19,22)
}


def directory(f,mod="CalamityMod",version="2.2.4",loader="2026.6."):
    def number():
        return struct.unpack('<I',f.read(4))[0]

    def string():
        n = 0
        for shift in range(0,35,7):
            b = f.read(1)[0]
            n |= (b & 127) << shift
            if b < 128:
                return f.read(n).decode('utf-8')
        raise ValueError('Invalid tMod string')

    if f.read(4) != b'TMOD' or not string().startswith(loader):
        raise ValueError(f'Expected the supplied {loader} tModLoader archive')
    f.seek(276,1)
    size = number()
    end = f.tell()+size
    if end != Path(f.name).stat().st_size or (string(),string()) != (mod,version):
        raise ValueError(f'Expected the complete {mod} {version} archive')
    rows = [(string(),number(),number()) for _ in range(number())]
    pos = f.tell()
    files = {}
    for name, length, packed in rows:
        files[name] = pos,length,packed
        pos += packed
    if pos != end:
        raise ValueError('Inconsistent archive directory')
    return files


def entry(f,files,key):
    start,length,packed=files[key]
    f.seek(start)
    data=f.read(packed)
    if packed!=length:
        data=zlib.decompress(data,-15)
    if len(data)!=length:
        raise ValueError('Incomplete entry: '+key)
    return data


def portal_material(noise):
    """Sample the supplied DoGPortal radial field once. GML animates its rotation.

    Only the central 2/3 of the input quad can contribute. Store the emissive
    component separately from the background so the renderer can add light.
    """
    side = 320
    field = bytearray()
    for j in range(side):
        y = ((j+.5)/side-.5)*2/3
        for i in range(side):
            x = ((i+.5)/side-.5)*2/3
            r = hypot(x,y)
            if r>=1/3:
                field.extend(bytes(4))
                continue
            theta = 41.2*r
            u = int(512*(.5+x*cos(theta)+y*sin(theta)))
            v = int(512*(.5+y*cos(theta)-x*sin(theta)))
            f = r*3
            intensity = noise[4*(v*512+u)]*(1-f)**2*(3-2*f)
            mix = f**.33
            rgb = (intensity*mix,intensity*(1-mix),intensity)
            field.extend([min(255,round(c/4)*4) for c in rgb]+[255])
    return side,bytes(field)


def dissolve_frames(pixels, noise, width, height, seed):
    """Bake the supplied HarshNoise cutout and its 0.05-wide emissive rim.

    The game loads the final form's own armor as ordinary sprite frames
    and supplies the changing edge color at draw time.
    """
    # Quantize to 20 cutoffs. The two masks can share a single strip.
    ash=bytearray()
    surface=bytearray(pixels)
    rim=bytearray(len(pixels))
    buckets=[[] for _ in range(20)]
    for y in range(height):
        row=((seed*103+y*256//height)%512)*512
        for x in range(width):
            p=4*(y*width+x)
            if pixels[p+3]:
                sample=noise[4*(row+(seed*73+x*256//width)%512)]
                buckets[sample*20//256].append(p)
    for bucket in buckets:
        for p in bucket:
            surface[p:p+4]=b'\0\0\0\0'
            rim[p:p+4]=b'\xff\xff\xff'+pixels[p+3:p+4]
        ash.extend(surface)
        ash.extend(rim)
        for p in bucket:
            rim[p:p+4]=b'\0\0\0\0'
    return ash


def laser_halo(pixels, width):
    """Keep the original pale violet feather and thin white lip, but bake
    their combined opacity so intersecting beams cannot add up to a flash.
    """
    # Three samples of the same Calamity light profile at the reference
    # widths. Convert the additive response on the arena sky to source-over.
    sky=(76,52,112)
    tint=(193,146,255)
    ice=(207,251,255)
    center=width//2
    row=bytearray()
    for x in range(width):
        d=abs(x-center)
        def light(scale):
            pos=center+round(d/scale)
            return pixels[4*pos]/255 if pos<width else 0
        violet=.35*light(1.46)+.89*light(1)
        white=.4*light(.66)
        rgb=[violet*v+white*w for v,w in zip(tint,ice)]
        opacity=min(1.,max(c/(255-bg) for c,bg in zip(rgb,sky)))
        if opacity:
            row.extend(min(255,round(bg+c/opacity)) for c,bg in zip(rgb,sky))
            row.append(round(opacity*255))
        else:
            row.extend((0,0,0,0))
    return bytes(row)*(len(pixels)//len(row))


def pulse_core(mask, width):
    """Feather the supplied LineThick mask across its actual edges.
    Centre its half-opacity contour on the damaging lane, not the canvas.
    """
    ink = [i for i, a in enumerate(mask[3:width*4:4]) if a >= 128]
    radius = (ink[-1] - ink[0] + 1) / 2
    row = bytearray()
    for i in range(width):
        d = abs(i + .5 - width/2) / radius
        t = max(0., min(1., (1.14 - d) / .28))
        opacity = t*t*(3-2*t)
        # Blue-black centre picks up the reflected light at the rim.
        rim = min(1., d)**5
        row.extend((round(6 + 16*rim), round(4 + 23*rim),
                    round(23 + 50*rim), round(255*opacity)))
    return bytes(row)*(len(mask)//len(row))


def warning_dash(glow, width):
    """Sample the laser's glow profile across a feathered light pulse."""
    pixels=bytearray()
    for y in range(64):
        t=(y+.5)/64
        envelope=min(1,4.8*t,3.75*(1-t))
        for x in range(48):
            d=(x-23.5)*26
            a=glow[4*round(width*.5+d)]
            pixels.extend((255,255,255,round(a*envelope*envelope*(3-2*envelope))))
    return base64.b64encode(zlib.compress(pixels,9)).decode('ascii')


def infernum_sprites(noise):
    """Read only the selected graphics in the supplied 2.0.1.35 archive."""
    mapping = {
        'antiHead':'DoGP2HeadAntimatter','antiHeadLit':'DoGP2HeadGlowAntimatter',
        'antiJaw':'DoGP2JawAntimatter',
        'antiPlate':'DoGP2BodyAntimatter','antiPlateLit':'DoGP2BodyGlowAntimatter',
        'antiTail':'DoGP2TailAntimatter','antiTailLit':'DoGP2TailGlowAntimatter',
        'inferno':'AcceleratingDoGBurst'
    }
    with INFERNUM.open('rb') as f:
        files=directory(f,'InfernumMode','2.0.1.35')
        for key,name in mapping.items():
            data=entry(f,files,'Content/BehaviorOverrides/BossAIs/DoG/'+name+'.rawimg')
            ver,w,h=struct.unpack_from('<III',data)
            frames=6 if key=='inferno' else 1
            if ver!=1 or len(data)!=12+w*h*4 or h%frames:
                raise ValueError('Invalid Infernum sprite '+name)
            h//=frames
            origin=17 if frames==6 else h//2
            encoded=base64.b64encode(zlib.compress(data[12:],9)).decode('ascii')
            yield f'{key}:DevourerOfGods_Texture({w},{h},{w//2},{origin},{frames},"{encoded}")'
            armor=('antiHead','antiJaw','antiPlate','antiTail')
            if key in ('antiJaw','antiHead','antiPlate'):
                yield rimlight(key,data[12:],w,h)
            if key in armor:
                strip=dissolve_frames(data[12:],noise,w,h,armor.index(key)+1)
                packed=base64.b64encode(zlib.compress(strip,6)).decode('ascii')
                yield f'{key}Ash:DevourerOfGods_Texture({w},{h},{w//2},{origin},40,"{packed}")'


def textures():
    names = dict(EXTRAS)
    for key, (part, ox, oy) in PARTS.items():
        path = 'NPCs/DevourerofGods/DevourerofGods'+part
        names[key] = path,ox,oy
        for suffix, tag in [('_Glow','Glow'),('_Glow_Cyan','C'),('_Glow_Purple','P')]:
            names[key+tag] = path+suffix,ox,oy
    result = []
    result.extend(column_textures())
    result.extend((reality_slice(),smear(),stargate(),matter(),ruptured_sky(),charge_star(),pressure_wave()))
    # Keep the native item-use timer and hand pose while the prop is in flight.
    vacant=base64.b64encode(zlib.compress(bytes(4))).decode('ascii')
    result.append(f'vacant:DevourerOfGods_Texture(1,1,0,0,1,"{vacant}")')
    with INFERNUM.open('rb') as f:
        table=directory(f,'InfernumMode','2.0.1.35')
        chinese=entry(f,table,'Assets/Fonts/BossIntroScreensFont.xnb')
        result.append(lunar_sprite(entry(f,table,'Content/BehaviorOverrides/BossAIs/EmpressOfLight/TheMoon.rawimg')))
        for i in (1,2):
            cloud=entry(f,table,f'Assets/ExtraTextures/GreyscaleObjects/NebulaGas{i}.rawimg')
            ver,w,h=struct.unpack_from('<III',cloud)
            if ver!=1 or len(cloud)!=12+w*h*4:
                raise ValueError('Invalid NebulaGas sheet')
            packed=base64.b64encode(zlib.compress(cloud[12:],9)).decode('ascii')
            result.append(f'gas{i}:DevourerOfGods_Texture({w},{h},{w//2},{h//2},1,"{packed}")')
    token=inventory_icon()
    payload=base64.b64encode(zlib.compress(token.tobytes(),9)).decode("ascii")
    result.append(f'token:DevourerOfGods_Texture({token.width},{token.height},{token.width//2},{token.height//2},1,"{payload}")')
    poses=list(flight_frames())
    detail=base64.b64encode(zlib.compress(b''.join(f.tobytes() for f in poses),9)).decode('ascii')
    result.append(f'relic:DevourerOfGods_Texture(60,60,30,30,{len(poses)},"{detail}")')
    with SOURCE.open('rb') as f:
        files = directory(f)
        result.extend(title_textures(chinese,entry(f,files,'Fonts/HPBarFont.xnb')))
        result.append(first_flame(entry(f,files,'ExtraTextures/Trails/ScarletDevilStreak.rawimg'),
                                  entry(f,files,'ExtraTextures/Trails/SylvestaffStreak.rawimg')))
        noise=entry(f,files,'ExtraTextures/GreyscaleGradients/HarshNoise.rawimg')[12:]
        result.extend(infernum_sprites(noise))
        for key,(name,ox,oy) in names.items():
            if name+'.rawimg' not in files and key not in PARTS and key not in EXTRAS:
                continue
            raw=entry(f,files,name+'.rawimg')
            ver,w,h = struct.unpack_from('<III',raw)
            if ver != 1 or len(raw)!=12+4*w*h:
                raise ValueError('Invalid RGBA texture: '+name)
            pixels=raw[12:]
            if key in ('rayLight','rayShade'):
                # The original profile is uniform along the beam. Its middle
                # strip spans the full lane with no repeated sprite seams.
                pixels=pixels[(h//2-8)*w*4:(h//2+8)*w*4]
                h=16
                if key=='rayLight':
                    result.append(f'dashGuide:DevourerOfGods_Texture(48,64,24,32,1,"{warning_dash(pixels,w)}")')
                    pixels=laser_halo(pixels,w)
                else:
                    profile = base64.b64encode(zlib.compress(pulse_core(pixels, w), 9)).decode('ascii')
                    result.append(f'pulseCore:DevourerOfGods_Texture({w},{h},{ox},{oy},1,"{profile}")')
            if key=='spiral':
                w,pixels=portal_material(pixels)
                h=w
                ox=oy=w//2
            data = base64.b64encode(zlib.compress(pixels,9)).decode('ascii')
            result.append(f'{key}:DevourerOfGods_Texture({w},{h},{ox},{oy},1,"{data}")')
            if key=='plate2':
                result.append(ridge_sprite(pixels,w,h,ox,oy))
    script="""$ErrorActionPreference='Stop'
Add-Type -Path hud_frame.cs -ReferencedAssemblies System.Drawing,System.Core
[HealthTrim]::Read((Resolve-Path -LiteralPath 'assets/bar-source.png').Path)
"""
    rows=subprocess.run(['powershell.exe','-NoProfile','-NonInteractive','-Command',script],
                        cwd=Path(__file__).parent,check=True,text=True,stdout=subprocess.PIPE).stdout.splitlines()
    for name,w,h,data in zip(('trim','liquid'),(1080,160),(144,34),rows,strict=True):
        raw=base64.b64decode(data,validate=True)
        if len(raw)!=w*h*4: raise ValueError(name)
        packed=base64.b64encode(zlib.compress(raw,9)).decode('ascii')
        result.append(f'{name}:DevourerOfGods_Texture({w},{h},0,0,1,"{packed}")')
    return '{'+',\n'.join(result)+'}'
