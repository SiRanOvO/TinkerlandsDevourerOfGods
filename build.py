"""Build the local encounter and the supplied media into one ZIP."""
import argparse
from collections import Counter
import re
import json
from pathlib import Path
from tempfile import NamedTemporaryFile
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo

from siranlib import LANGUAGES, check_version, script_record, verify_package
from content import compile_content
from art import textures
from soundpack import bank
from dialogue import lines, farewell, intermission
from flyby import flight_path, FOCAL, MOON_Z

ROOT = Path(__file__).resolve().parent
VERSION = '1.1.0'
SCRIPT_ID = 64760
CONFIG = json.loads((ROOT / 'siranlib.json').read_text(encoding='utf-8'))
PREFIX = CONFIG['prefix']
PINYIN = CONFIG['pinyin']
KEY = PREFIX + '@main'


def build(destination):
    check_version(VERSION)
    names = ['widgets.gml', 'records.gml', 'path.gml', 'balance.gml', 'fight.gml', 'flow.gml',
             'attacks.gml', 'volley.gml', 'patterns.gml', 'dive.gml', 'fracture.gml', 'lightpaths.gml',
             'realm.gml', 'beyond.gml', 'star_gate.gml', 'counter.gml',
             'rift.gml', 'overture.gml', 'sky_pass.gml', 'reveal.gml',
             'rush.gml', 'pursuit.gml', 'finale.gml', 'render.gml',
             'hud.gml', 'audio.gml', 'dialogue.gml', 'main.gml']
    if PINYIN:
        names.insert(0, 'pinyin_data.gml')
    source = chr(10).join((ROOT / 'src' / n).read_text(encoding='utf-8') for n in names)
    # The runtime shares one namespace across these GML modules.
    functions = Counter(re.findall(r'(?m)^function\s+(\w+)\s*\(',source))
    repeated = [name for name, count in functions.items() if count > 1]
    if repeated:
        raise ValueError('Duplicate GML functions: ' + ', '.join(repeated))
    content, registration = compile_content(ROOT, PREFIX, SCRIPT_ID)
    source = registration + chr(10) + source.replace('@ART@',textures()).replace('@LINES@',lines()).replace('@FAREWELL@',farewell())
    source = source.replace('@INTERMISSION@',intermission())
    source = source.replace('@SKYPATH@',flight_path()).replace('@MOON_PLANE@',str(FOCAL/MOON_Z))
    slot,pcm,table = bank()
    source = (source.replace('@SOUND_TABLE@',table).replace('@SOUND_MEMBER@',slot.filename)
              .replace('@PACKAGE@',f'{PREFIX}_{VERSION}.zip'))
    callback = PREFIX + '_Summon'
    token = f'items/{PREFIX}@worm.json'
    item = json.loads(content[token])
    item.update(type='Usable', action=10, auto_swing=0, speed=100, damage=1,
                hp_recover=0, mp_recover=0, aim_range=1, actions_per_second=1,
                swing_arc=180, consume_duration=18, ingame_sprite=item['icon'],
                cs_onitemuse=callback, consumable=0)
    content[token] = json.dumps(item,ensure_ascii=False).encode('utf-8')
    entries = {lang: b'{}' for lang in LANGUAGES}
    entries.update(content)
    scripts = {}
    summon = (ROOT / 'src/summon.gml').read_text(encoding='utf-8')
    for key,ident,body in [(KEY,SCRIPT_ID,source),(callback,SCRIPT_ID+1,summon)]:
        member = f'scripts/{key}.json'
        entries[member] = json.dumps(script_record(key,ident,body),ensure_ascii=False).encode('utf-8')
        scripts[member] = body
    if PINYIN:
        entries['LICENSE-pypinyin.txt'] = (ROOT / 'third_party/LICENSE-pypinyin.txt').read_bytes()
    destination.mkdir(parents=True, exist_ok=True)
    output = destination / f'{PREFIX}_{VERSION}.zip'
    # Keep the previous output intact until the new ZIP passes verification.
    temp = NamedTemporaryFile(dir=destination, suffix='.tmp', delete=False)
    staged = Path(temp.name)
    try:
        with temp, ZipFile(temp, 'w') as archive:
            archive.comment = f'{PREFIX} {VERSION}'.encode()
            archive.writestr(slot,pcm,compress_type=ZIP_STORED)
            for name, payload in entries.items():
                archive.writestr(ZipInfo(name), payload, compress_type=ZIP_DEFLATED)
        with ZipFile(staged) as archive:
            verify_package(archive, scripts)
            if archive.read(slot.filename)!=pcm:
                raise ValueError('Invalid audio bank')
        staged.replace(output)
    finally:
        staged.unlink(missing_ok=True)
    return output


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out-dir', type=Path, default=ROOT)
    print(build(parser.parse_args().out_dir))
