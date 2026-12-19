"""Generate pixel textures and first-person gauntlets. Requires Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw
import random

ROOT = Path(__file__).resolve().parents[1] / "assets" / "fps"
ROOT.mkdir(parents=True, exist_ok=True)
INK = "#17151d"
IRON = "#42424b"
MID = "#68636a"
LIT = "#a39788"
GOLD = "#d69a48"
FIRE = "#f46d38"

def wall():
    rng = random.Random(72)
    im = Image.new("RGB", (64,96), INK)
    d = ImageDraw.Draw(im)
    for y in range(0,96,16):
        for x in range(-16 if y%32 else 0,64,32):
            d.rectangle((x+1,y+1,x+30,y+14),fill=rng.choice(["#443338","#4d3839","#3c3035"]))
            d.line((x+2,y+2,x+29,y+2),fill="#705046")
            for k in range(20):
                px,py=x+rng.randrange(2,30),y+rng.randrange(3,14)
                d.point((px,py),fill=rng.choice(["#594044","#362b31","#604447"]))
    d.rectangle((0,0,63,5),fill=IRON)
    d.line((0,2,63,2),fill=MID,width=2)
    d.rectangle((0,90,63,95),fill=IRON)
    d.rectangle((18,21,45,71),fill=INK,outline=MID,width=2)
    d.rectangle((22,25,41,67),fill="#672b26",outline=GOLD)
    for y in range(28,65,6):
        d.rectangle((24,y,39,y+2),fill=FIRE)
        d.line((25,y,38,y),fill="#ffbc69")
    for x,y in [(4,9),(59,9),(4,85),(59,85),(19,23),(44,23),(19,69),(44,69)]:
        d.rectangle((x-1,y-1,x+1,y+1),fill=INK)
        d.point((x,y-1),fill=LIT)
    im.save(ROOT/"wall.png")

def hand(caster=False):
    im=Image.new("RGBA",(160,112))
    d=ImageDraw.Draw(im)
    def poly(p,c): d.polygon(p,fill=c,outline=INK,width=2)
    poly([(159,109),(151,84),(125,65),(110,64),(99,76),(102,96),(115,111)],INK)
    poly([(157,110),(146,87),(123,72),(111,72),(105,83),(113,101),(123,111)],IRON)
    poly([(119,78),(132,82),(150,101),(142,110),(122,100),(111,88)],MID)
    d.line([(119,80),(130,86),(143,99)],fill=LIT,width=2)
    poly([(108,68),(116,64),(130,70),(135,82),(124,91),(111,86),(102,78)],IRON)
    d.line([(108,69),(118,69),(128,75)],fill=GOLD,width=3)
    for x,y in [(113,76),(124,81),(133,95)]:
        d.rectangle((x-2,y-2,x+2,y+2),fill=INK)
        d.rectangle((x-1,y-1,x+1,y+1),fill=GOLD)
    poly([(104,78),(94,69),(92,56),(99,51),(111,53),(121,65),(120,73),(113,80)],MID)
    for i in range(4):
        x=96+i*5
        y=56+i*2
        poly([(x,y),(x+3,y-4),(x+8,y-1),(x+7,y+7),(x+3,y+9),(x,y+5)],IRON)
        d.line((x+2,y,x+5,y-1),fill=LIT,width=1)
    if caster:
        poly([(91,57),(85,43),(86,29),(96,23),(109,27),(116,40),(113,58),(103,64)],IRON)
        poly([(88,37),(91,29),(103,29),(111,38),(109,49),(98,53),(90,47)],MID)
        d.ellipse((92,32,107,47),fill="#572e29",outline=GOLD,width=2)
        d.ellipse((96,35,104,43),fill=FIRE,outline="#ffc87a")
        d.line((91,51,108,55),fill=GOLD,width=2)
    else:
        poly([(86,62),(92,53),(100,55),(108,65),(105,73),(96,75)],GOLD)
        d.line((87,63,101,69),fill=LIT,width=2)
    im.save(ROOT/("hand_caster.png" if caster else "hand_flail.png"))

def enemy(kind):
    im=Image.new("RGBA",(64,80))
    d=ImageDraw.Draw(im)
    accents=["#ef6938","#eab25a","#c97445","#ffb34e","#72aab5","#d45c42","#a6c2c4","#c58b50"]
    a=accents[kind]
    def p(points,c): d.polygon(points,fill=c,outline=INK,width=2)
    d.ellipse((9,69,55,77),fill=(20,15,22,100))
    p([(17,46),(13,67),(8,71),(9,76),(25,76),(29,52)],IRON)
    p([(36,51),(39,72),(56,76),(56,70),(49,65),(48,45)],MID)
    p([(15,27),(7,32),(3,49),(9,57),(17,53),(22,35)],MID)
    p([(47,28),(56,32),(61,51),(55,58),(48,53),(43,38)],IRON)
    p([(17,27),(26,22),(41,22),(50,29),(49,49),(39,58),(24,56),(15,46)],IRON)
    p([(20,29),(29,25),(43,27),(46,42),(37,49),(23,45)],MID)
    d.ellipse((26,31,38,43),fill=INK,outline=GOLD,width=2)
    d.ellipse((29,34,35,40),fill=a)
    p([(20,17),(25,8),(39,6),(46,16),(43,26),(34,30),(23,25)],MID)
    p([(22,17),(32,14),(44,17),(42,23),(26,23)],INK)
    d.line((26,18,39,18),fill=a,width=2)
    if kind in (1,2,6):
        p([(4,32),(13,26),(20,32),(17,55),(8,59),(3,48)],IRON)
        d.line((8,34,8,50),fill=GOLD,width=2)
    if kind in (3,7):
        p([(21,15),(15,5),(25,10),(29,16)],a)
        p([(37,12),(48,4),(44,17)],a)
    for x,y in [(20,32),(43,32),(22,48),(41,48)]:
        d.rectangle((x,y,x+2,y+2),fill=GOLD)
    im.save(ROOT/f"enemy_{kind}.png")

def left_hand():
    im=Image.new("RGBA",(90,100))
    d=ImageDraw.Draw(im)
    def p(points,c): d.polygon(points,fill=c,outline=INK,width=2)
    p([(0,99),(0,79),(20,55),(35,50),(53,62),(49,77),(24,99)],IRON)
    p([(0,91),(14,72),(31,59),(43,65),(26,85),(8,99)],MID)
    d.line([(2,85),(17,70),(30,64)],fill=LIT,width=2)
    p([(25,56),(33,45),(46,42),(59,48),(60,59),(48,69),(35,67)],IRON)
    d.line([(29,54),(38,48),(48,49)],fill=GOLD,width=3)
    p([(38,47),(38,34),(45,23),(56,19),(67,25),(70,38),(61,49),(50,55)],MID)
    for i in range(4):
        x=42+i*6
        y=28-i%2*2
        p([(x,y+10),(x-1,y),(x+3,y-5),(x+8,y-3),(x+8,y+5),(x+4,y+11)],IRON)
        d.line((x+1,y,x+5,y-3),fill=LIT,width=1)
    p([(39,43),(44,35),(53,37),(59,45),(54,51),(47,47)],GOLD)
    for x,y in [(33,58),(43,62),(13,79)]:
        d.rectangle((x-2,y-2,x+2,y+2),fill=INK)
        d.rectangle((x-1,y-1,x+1,y+1),fill=GOLD)
    im.save(ROOT/"hand_left.png")

def held_weapons():
    for name in ("blade", "scatter"):
        im=Image.new("RGBA",(160,112))
        d=ImageDraw.Draw(im)
        def p(points,c): d.polygon(points,fill=c,outline=INK,width=2)
        if name=="blade":
            p([(102,71),(92,68),(37,16),(30,3),(45,10),(102,57),(110,67)],MID)
            p([(97,61),(37,10),(48,30),(91,68)],LIT)
            d.line([(37,10),(94,62)],fill="#e0c79e",width=2)
            p([(83,66),(100,49),(106,52),(91,73)],GOLD)
            base=Image.open(ROOT/"hand_flail.png").convert("RGBA")
        else:
            p([(105,67),(85,63),(55,43),(51,29),(63,20),(99,36),(114,51)],IRON)
            p([(57,28),(67,24),(101,40),(99,49),(64,38)],MID)
            p([(51,29),(56,22),(67,24),(69,35),(62,43),(53,39)],GOLD)
            d.ellipse((53,27,63,37),fill=INK,outline=LIT,width=2)
            d.line([(72,32),(96,44)],fill=FIRE,width=3)
            d.line([(75,42),(90,52)],fill=GOLD,width=2)
            base=Image.open(ROOT/"hand_caster.png").convert("RGBA")
        im.alpha_composite(base)
        im.save(ROOT/f"hand_{name}.png")

def melee_variants():
    for name in ("maul","batons"):
        im=Image.new("RGBA",(160,112))
        d=ImageDraw.Draw(im)
        def p(points,c): d.polygon(points,fill=c,outline=INK,width=2)
        p([(102,70),(91,65),(45,18),(49,13),(108,61)],MID)
        d.line((48,18,96,62),fill=LIT,width=2)
        if name=="maul":
            p([(26,13),(37,3),(56,11),(65,23),(55,34),(33,25)],IRON)
            p([(28,13),(38,7),(53,13),(57,20),(47,24),(31,19)],MID)
            d.line((35,12,48,17),fill=GOLD,width=3)
        else:
            p([(22,3),(30,1),(57,31),(50,37)],IRON)
            d.line((25,6,53,32),fill=LIT,width=2)
            p([(65,55),(69,50),(88,70),(83,75)],GOLD)
        im.alpha_composite(Image.open(ROOT/"hand_flail.png").convert("RGBA"))
        im.save(ROOT/f"hand_{name}.png")

wall()
hand()
hand(True)
left_hand()
held_weapons()
melee_variants()
for k in range(8): enemy(k)
