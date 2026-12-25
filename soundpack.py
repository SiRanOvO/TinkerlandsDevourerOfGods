"""Import the user's tMod music and SFX only. No game code is loaded."""
from hashlib import sha256
import json
import os
from pathlib import Path
import shutil
import subprocess
from zipfile import ZipInfo
from art import SOURCE, INFERNUM, REFERENCE, directory, entry

MUSIC = Path(os.environ.get('DOG_MUSIC', REFERENCE/'CalamityModMusic.tmod'))
CUES = {
    'summon':'Custom/DevourerSpawn','crack':'Custom/DevourerRiftBuilding',
    'lift':'Custom/AstralBeaconOrbPulse','signal':'Custom/AstralBeaconUse',
    'tear':'Custom/DevourerRiftOpen','rush':'Custom/DevourerAttack',
    'seal':'NPCHit/CryogenPhaseTransitionCrack',
    'bite':'NPCHit/OtherworldlyHit',
    **{f'ice{i}':f'NPCHit/CryogenHit{i}' for i in range(1,4)},
    'bolt':'Custom/DoGFireball','warn':'Custom/DoGLaserWallSpawn',
    'thin':'Custom/DoGLaserWallLightAttack','heavy':'Custom/DoGLaserWallBigAttack',
    'cross':'Custom/DoGLaserWallBigAttack2','die':'NPCKilled/DevourerDeath',
    'impact':'NPCKilled/DevourerDeathImpact',
    **{f'split{i}':f'NPCKilled/DevourerSegmentBreak{i}' for i in range(1,5)}
}
# Only these nonmusical cues from the supplied Remix archive are needed.
REMIX = REFERENCE/'DevourerOfGodsXe02.tmod'
REMIX_CUES = {'chomp':'DoG_Bite','sight':'PredictiveDive_Telegraph','shatter':'Rift_Crack',
              'accent':'Menu_Tick','steel':'DoG_Hurt_Extra'}
SONGS={'phase1':'Phase1','phase2':'Phase2','eulogy':'Eulogy'}


def decoder():
    if path:=os.environ.get('DOG_FFMPEG') or shutil.which('ffmpeg'):
        return path
    raise FileNotFoundError('Set DOG_FFMPEG to the local FFmpeg executable')


def recordings():
    with SOURCE.open('rb') as f:
        files=directory(f)
        for key,name in CUES.items():
            yield key,1,entry(f,files,'Sounds/'+name+'.ogg')
    with INFERNUM.open('rb') as f:
        files=directory(f,'InfernumMode','2.0.1.35')
        yield 'laugh',1,entry(f,files,'Assets/Sounds/Custom/DevourerOfGods/DoGLaugh.ogg')
    with REMIX.open('rb') as f:
        files=directory(f,'DevourerOfGodsXe02','1.0','2026.9.')
        for key,name in REMIX_CUES.items():
            yield key,1,entry(f,files,'Assets/Sounds/'+name+'.ogg')
    with MUSIC.open('rb') as f:
        files=directory(f,'CalamityModMusic','2.1','2025.12.')
        for key,name in SONGS.items():
            yield key,2,entry(f,files,'Sounds/Music/DevourerofGods'+name+'.ogg')


def bank():
    ff=decoder()
    index={}
    pcm=bytearray()
    for key,channels,source in recordings():
        args=[ff,'-nostdin','-loglevel','error','-f','ogg','-i','pipe:0','-map','0:a:0','-ac',str(channels),
              '-ar','48000','-f','s16le','pipe:1']
        raw=subprocess.run(args,input=source,stdout=subprocess.PIPE,check=True).stdout
        if not raw or len(raw)%(2*channels):
            raise ValueError(key)
        index[key]=[len(pcm),len(raw),48000,channels]
        pcm.extend(raw)
        if key=='cross':
            # The 36 rapid strikes use the attack from this exact recording.
            # Fade its decay before a third copy can stack. The final strike
            # plays the untouched full-length cue including its low tail.
            trimmed=subprocess.run([ff,'-nostdin','-loglevel','error','-f','s16le',
                '-ar','48000','-ac','1','-i','pipe:0','-af',
                'atrim=end_sample=15360,afade=t=out:ss=8640:ns=6720','-f','s16le','pipe:1'],
                input=raw,stdout=subprocess.PIPE,check=True).stdout
            index['pulse']=[len(pcm),len(trimmed),48000,1]
            pcm.extend(trimmed)
    member=ZipInfo('devourer-'+sha256(pcm).hexdigest()[:16]+'.pcm')
    for row in index.values():
        row[0]+=30+len(member.filename)
    return member,pcm,json.dumps(json.dumps(index,separators=(',',':')))
