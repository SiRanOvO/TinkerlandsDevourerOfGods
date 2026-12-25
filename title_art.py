"""Render just the two rows of each supplied boss-intro font at build time."""
import base64
import codecs
import io
from pathlib import Path
import struct
import subprocess
import zlib
from PIL import Image


def _string_size(stream):
    n = 0
    for shift in range(0, 35, 7):
        b = stream.read(1)[0]
        n |= (b & 127) << shift
        if b < 128:
            return n
    raise ValueError('Invalid XNB type length')


def _font(data, letters):
    raw = subprocess.run(['pwsh.exe', '-NonInteractive', '-NoProfile', '-File',
                          str(Path(__file__).with_name('read_font.ps1'))],
                         input=data, stdout=subprocess.PIPE, check=True).stdout
    f = io.BytesIO(raw)

    def read(fmt):
        return struct.unpack('<'+fmt, f.read(struct.calcsize('<'+fmt)))

    for _ in range(_string_size(f)):
        f.seek(_string_size(f)+4, 1)
    shared, reader, spacing, line_height, default, pages = read('BBfiBi')
    if (shared,reader,default) != (0,1,42):
        raise ValueError('Unexpected DynamicSpriteFont')
    found = {}
    for _ in range(pages):
        kind,fmt,w,h,mips,n = read('B5i')
        if (kind,fmt,mips,n) != (2,5,1,w*h):
            raise ValueError('Expected one DXT3 spritefont texture')
        packed = f.read(n)
        bounds, count = read('Bi')
        rectangles = [read('4i') for _ in range(count)]
        cropping, count2 = read('Bi')
        origins = [read('4i') for _ in range(count2)]
        table, count3 = read('Bi')
        if (bounds,cropping,table,count2,count3) != (3,3,5,count,count):
            raise ValueError('Invalid XNB font page')
        decoder = codecs.getincrementaldecoder('utf-8')()
        chars = ''
        while len(chars) < count:
            chars += decoder.decode(f.read(1))
        kerning, count4 = read('Bi')
        if (kerning,count4) != (7,count):
            raise ValueError('Invalid XNB spacing')
        advance = [read('3f') for _ in range(count)]
        if not letters.intersection(chars):
            continue
        page = Image.frombytes('RGBA',(w,h),packed,'bcn',2).getchannel('A')
        for i,ch in enumerate(chars):
            if ch not in letters:
                continue
            x,y,gw,gh = rectangles[i]
            mask = page.crop((x,y,x+gw,y+gh))
            before,inner,after = advance[i]
            found[ch] = (mask, round(before)+origins[i][0], origins[i][1],
                         round(before+inner+after+spacing))
        if letters.issubset(found):
            return line_height,found
    raise ValueError(f'Missing title characters {letters.difference(found)}')


def title_rows(data, strings):
    line_height, chars = _font(data,set(''.join(strings)) - {' '})
    for line in strings:
        x = 0
        row = Image.new('L',((line_height+16)*len(line),line_height*2))
        for ch in line:
            if ch==' ':
                x += round(line_height*.45)
                continue
            mask,dx,dy,advance = chars[ch]
            row.paste(mask,(x+dx,line_height//2+dy))
            x += advance + round(line_height*.04)
        row = row.crop(row.getbbox())
        glyphs = Image.new('RGBA',row.size,'white')
        glyphs.putalpha(row)
        yield glyphs


def title_textures(chinese,english):
    fonts = ((chinese,('自命不凡的','神明吞噬者'),'CN'),
             (english,('The Conceited','Devourer of Gods'),'EN'))
    for data,strings,lang in fonts:
        for key,row in zip(('rank','name'),title_rows(data,strings),strict=True):
            payload = base64.b64encode(zlib.compress(row.tobytes(),9)).decode('ascii')
            yield f'card{key}{lang}:DevourerOfGods_Texture({row.width},{row.height},0,0,1,"{payload}")'
