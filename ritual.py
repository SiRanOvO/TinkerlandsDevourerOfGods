"""Keep the 17 x 15 inventory design and render hard-edged airborne poses."""
from PIL import Image, ImageDraw, ImageFilter


def master():
    canvas=Image.new('RGBA',(512,384))
    draw=ImageDraw.Draw(canvas)
    edge='#21162f'
    dark='#2d2b4d'
    steel='#4c4f85'
    slate='#646c9c'
    silver='#9a8cbf'
    glint='#b8d3de'
    blue='#2797ab'
    frost='#adf8fa'
    aqua='#52d6ee'

    def face(color,*pts):
        draw.polygon([(round(4*x),round(4*y)) for x,y in pts],color)

    for side in (1,-1):
        def plate(color,*pts):
            face(color,*[(x,48+side*(y-48)) for x,y in pts])

        rim=glint if side==1 else silver
        # Interlocked keel and swept-back spur.
        plate(edge,(35,48),(39,28),(62,13),(83,21),(96,13),(114,13),(104,28),
              (113,35),(112,39),(127,48))
        plate(dark,(55,47),(70,21),(84,25),(97,17),(107,15),(98,31),(109,35),(104,41),(120,48))
        plate(steel,(76,41),(82,26),(98,18),(108,15),(94,34),(99,40))
        plate(rim,(82,27),(98,16),(108,15),(102,19),(94,21))
        plate(silver,(87,29),(99,21),(94,28),(85,34))
        plate(edge,(67,46),(86,31),(105,31),(113,37),(101,38),(96,46))
        plate(slate,(77,42),(91,32),(105,33),(109,36),(99,36),(93,43))
        plate(rim,(77,42),(90,32),(101,33),(91,35),(86,40))

        # Upper and lower crooks share the item's original negative space.
        plate(edge,(3,43),(3,31),(9,22),(19,16),(37,12),(31,5),(45,6),
              (64,15),(74,13),(85,19),(93,27),(83,33),(75,43),(64,41),(56,35),
              (45,39),(37,31),(22,29),(14,33),(9,42),(7,46))
        plate(steel,(6,38),(7,29),(14,22),(26,17),(43,14),(36,8),(49,11),
              (61,16),(69,25),(64,31),(54,33),(42,35),(35,27),(21,26),(12,30))
        plate(silver,(6,35),(8,26),(17,20),(32,15),(45,15),(36,8),(51,13),
              (59,19),(46,20),(34,24),(19,25),(10,31))
        plate(rim,(7,30),(10,25),(19,18),(35,14),(45,15),(29,18),(17,22))
        plate(dark,(17,25),(30,19),(41,18),(32,25),(45,31),(40,31),(35,27),(23,28))
        plate(edge,(36,22),(51,16),(60,17),(48,23),(43,32),(36,26))
        plate(blue,(8,39),(11,30),(20,24),(31,22),(26,26),(17,29),(12,33))
        plate(aqua,(11,33),(15,27),(25,23),(30,23),(23,26),(16,29))
        plate(frost,(17,28),(21,25),(27,24),(23,26))

        # Skewed facets around the recessed power crystal.
        plate(dark,(41,29),(49,22),(59,18),(66,17),(75,23),(82,21),(88,26),
              (76,34),(69,41),(58,31),(46,32))
        plate(slate,(42,29),(49,21),(59,17),(64,20),(57,26),(47,28),(43,32))
        plate(rim,(43,26),(49,20),(58,17),(55,20),(49,23))
        plate('#9954b0',(49,28),(58,22),(55,27),(46,31))
        plate(edge,(54,31),(62,20),(71,16),(82,24),(75,33),(68,42))
        plate(silver,(58,29),(63,21),(71,18),(78,24),(70,25),(65,34))
        plate(rim,(61,25),(65,19),(71,18),(75,21),(66,22))
        plate(steel,(65,34),(70,25),(78,24),(74,30),(69,35))
        plate(aqua,(69,30),(72,25),(76,25),(73,29))
        plate(edge,(37,48),(49,34),(59,28),(71,36),(82,43),(100,39),(112,41),(125,48))
        plate(steel,(70,46),(87,43),(100,40),(110,42),(118,48))
        plate(blue,(73,48),(96,44),(105,40),(121,48))
        plate(aqua,(72,48),(94,46),(105,42),(119,48))
        plate(frost,(96,47),(105,43),(114,47),(103,45))

    face(edge,(33,48),(46,34),(58,26),(81,48),(58,70),(45,62))
    face(silver,(37,48),(57,30),(76,48),(57,66))
    face(dark,(40,48),(57,33),(74,48),(57,64))
    face('#924ca6',(41,48),(57,34),(72,48),(57,62))
    face('#fc6dca',(41,48),(57,34),(70,48),(56,58))
    face('#ffbace',(41,48),(57,34),(56,47))
    face('#df40ac',(42,48),(56,47),(57,61))
    face('#fff1fc',(47,47),(55,43),(57,36),(59,44),(67,48),(59,50),(56,56),(54,50))

    return canvas


REST_ANGLE=4
FLIGHT_STEPS=72
SWATCH=bytes.fromhex('21162f 2a1a30 2d2b4d 4c4f85 4f4573 646c9c 9a8cbf b8d3de '
                     '687999 2797ab 84b0b0 add9ca 52d6ee 9954b0 924ca6 fc6dca ffbace fff1fc')


def _palette(img,threshold):
    palette=Image.new('P',(1,1))
    palette.putpalette(list(SWATCH))
    shape=img.getchannel('A').point(lambda a: 255 if a>=threshold else 0)
    colors=img.convert('RGB').filter(ImageFilter.UnsharpMask(radius=.9,percent=105,threshold=7))
    colors=colors.quantize(palette=palette,dither=Image.Dither.NONE).convert('RGBA')
    colors.putalpha(shape)
    return colors


def _plane():
    plane=Image.new('RGBA',(640,640))
    plane.paste(master(),(92,128))
    return plane


def _pose(plane,width,angle):
    side=2*round(width*5/8)
    image=plane.rotate(angle,resample=Image.Resampling.NEAREST)
    return _palette(image.resize((side,side),Image.Resampling.LANCZOS),124)


def inventory_icon():
    """Slot-sized drawing of the selected pose. Match the native pick's border."""
    colors={
        '#':'110a20', 'D':'392454', 's':'575198', 'v':'9083dc',
        'l':'cbbfff', 'w':'fff4ff', 't':'237694', 'a':'37cadd',
        'c':'a7ffff', 'm':'961763', 'p':'f83e9a', 'r':'ff91d2',
    }
    rows=(
        '.....###....##...',
        '...##vls##.#v#...',
        '..#wllsvsv#ls#...',
        '.#lc##sDs#vD#....',
        '#ac#.#vl#Dsv##...',
        '#t#..#D#p#slD##..',
        '##....#rwr##ta##.',
        '.....#pwrrpDtcca#',
        '##....#ppp##ta##.',
        '#t#..#D#m#svD#...',
        '#ac#.#sv#Dsv##...',
        '.#vl##sDs#lD#....',
        '..#vlvsvs##vs#...',
        '...##svD#..###...',
        '.....###.........',
    )
    palette={char:bytes.fromhex(color+'ff') for char,color in colors.items()}
    palette['.']=bytes(4)
    pixels=b''.join(palette[c] for row in rows for c in row)
    return Image.frombytes('RGBA',(len(rows[0]),len(rows)),pixels)


def flight_frames():
    # Two growing turns before the beam, then one constant-size looping turn.
    plane=_plane()
    for i in range(FLIGHT_STEPS):
        u=i/(FLIGHT_STEPS-1)
        width=17+30*(u*(1.35-.35*u))
        angle=REST_ANGLE-720*(.74*u+.26*u*u)
        image=_pose(plane,width,angle)
        frame=Image.new('RGBA',(60,60))
        frame.paste(image,((60-image.width)//2,)*2,image)
        yield frame
    for i in range(36):
        still=_pose(plane,47,REST_ANGLE-10*i)
        frame=Image.new('RGBA',(60,60))
        frame.paste(still,((60-still.width)//2,)*2,still)
        yield frame
