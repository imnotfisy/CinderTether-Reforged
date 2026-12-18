"""Render the hand-drawn CinderTether portrait plates. Requires Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageColor
import math, random

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "story"
S = 3
INK = "#17151c"
SHADOW = "#29232b"
STEEL = ("#34313a", "#62616a", "#aaa29a")
GOLD = ("#59402d", "#b77b3d", "#f4c779")
RED = ("#582b35", "#a24b42", "#ef8b57")
BLUE = ("#293d4c", "#487586", "#8bc1c1")
GREEN = ("#303d36", "#66794c", "#bdad72")
SKIN = ("#754539", "#bc7959", "#efb88a")

def rgb(c):
    return ImageColor.getrgb(c)

def mix(a,b,t):
    return tuple(round(x+(y-x)*t) for x,y in zip(rgb(a),rgb(b)))

class Plate:
    def __init__(self, colors, seed):
        self.im = Image.new("RGB",(128*S,128*S),INK)
        self.d = ImageDraw.Draw(self.im)
        self.rng = random.Random(seed)
        self.rect((3,3,125,125),colors[0])
        for y in range(5,123):
            self.line([(5,y),(123,y)],mix(colors[1],colors[0],y/150),1/3)
        # Engraved concentric machinery behind the subject.
        for r in (37,43,49):
            self.ellipse((64-r,51-r,64+r,51+r),None,colors[0],1)
        for a in range(0,360,15):
            t=math.radians(a)
            self.line([(64+43*math.cos(t),51+43*math.sin(t)),
                       (64+47*math.cos(t),51+47*math.sin(t))],colors[2],1)
        for x in range(8,124,13):
            self.line([(x,5),(x-5,18)],colors[0],1)
        for x,y in ((7,7),(120,7),(7,120),(120,120)):
            self.rivet(x,y,2)
    def pts(self,p):
        return [(round(x*S),round(y*S)) for x,y in p]
    def rect(self,b,c,outline=None,w=1):
        self.d.rectangle(tuple(round(v*S) for v in b),fill=c,outline=outline,width=max(1,round(w*S)))
    def ellipse(self,b,c=None,outline=None,w=1):
        self.d.ellipse(tuple(round(v*S) for v in b),fill=c,outline=outline,width=max(1,round(w*S)))
    def line(self,p,c,w=1):
        self.d.line(self.pts(p),fill=c,width=max(1,round(w*S)),joint="curve")
    def shape(self,p,c,outline=None,w=1):
        self.d.polygon(self.pts(p),fill=c)
        if outline: self.line(p+[p[0]],outline,w)
    def shade(self,p,pal):
        # A lit edge and shadow give each metal or cloth panel a bevel.
        mask=Image.new("L",self.im.size)
        ImageDraw.Draw(mask).polygon(self.pts(p),fill=255)
        layer=Image.new("RGB",self.im.size)
        d=ImageDraw.Draw(layer)
        xs=[x for x,y in p]; ys=[y for x,y in p]
        lo,hi=min(xs),max(xs)
        for x in range(round(lo*S),round(hi*S)+1):
            t=(x/S-lo)/max(1,hi-lo)
            v=max(0,min(1,0.98-abs(t-0.31)*1.35))
            col=mix(pal[0],pal[1],min(1,v*1.7)) if v<0.59 else mix(pal[1],pal[2],(v-0.59)/0.41)
            d.line((x,round(min(ys)*S),x,round(max(ys)*S)),fill=col)
        self.im.paste(layer,(0,0),mask)
        self.line(p+[p[0]],INK,1.5)
    def rivet(self,x,y,r=2):
        self.ellipse((x-r,y-r,x+r,y+r),INK)
        self.ellipse((x-r+0.6,y-r+0.5,x+r-0.5,y+r-0.5),GOLD[1])
        self.line([(x-0.8,y-0.9),(x+0.3,y-1)],GOLD[2],0.7)
    def shoulders(self,pal,accent):
        self.shape([(8,126),(13,108),(29,92),(46,84),(82,83),(103,94),(118,111),(124,126)],INK)
        self.shade([(11,125),(17,108),(32,96),(49,88),(79,88),(101,96),(115,110),(121,126)],pal)
        self.shape([(37,94),(48,89),(64,105),(80,89),(92,95),(82,126),(46,126)],SHADOW,INK)
        self.shade([(16,108),(29,96),(40,97),(45,107),(41,119),(15,123)],pal)
        self.shade([(89,96),(100,97),(113,108),(118,121),(88,119),(83,108)],pal)
        for x,y in ((21,110),(35,104),(92,105),(108,111)):
            self.rivet(x,y,2)
        self.line([(20,118),(37,113)],accent[1],1.5)
        self.line([(94,113),(110,118)],accent[1],1.5)
        self.shade([(44,89),(51,84),(62,94),(69,98),(79,85),(87,90),(77,105),(64,110),(50,103)],(accent[0],accent[1],accent[2]))
        self.line([(49,92),(57,99),(65,103),(76,98)],accent[2],1)
        self.rect((59,109,69,120),INK)
        self.rect((61,110,67,117),GOLD[1])
        self.line([(62,111),(66,111)],GOLD[2],1)
    def face(self,skin=SKIN):
        self.shade([(43,40),(54,29),(76,29),(88,43),(87,67),(80,81),(67,91),(56,88),(45,76),(39,60)],skin)
        self.shape([(44,57),(48,70),(54,79),(60,83),(56,86),(47,76),(42,64)],skin[0])
        self.shape([(76,38),(85,46),(84,60),(79,63),(77,52)],skin[1])
        # Eyes, brows, nose and mouth are drawn independently at pixel scale.
        self.line([(47,52),(52,49),(58,50)],INK,2)
        self.line([(69,50),(76,48),(81,51)],INK,2)
        for x,y in ((49,56),(71,55)):
            self.shape([(x-1,y),(x+3,y-2),(x+8,y),(x+4,y+3)],"#e8c29a",INK,0.8)
            self.ellipse((x+3,y-1,x+6,y+3),BLUE[1],INK,0.6)
            self.rect((x+4,y-1,x+5,y),GOLD[2])
        self.line([(64,54),(61,65),(65,67)],skin[0],1.5)
        self.line([(62,72),(68,73),(72,71)],skin[0],1.4)
        self.line([(63,76),(69,76)],skin[2],0.8)
        self.line([(47,63),(51,65)],skin[2],1)
    def helmet(self,pal,accent,variant):
        self.shade([(34,46),(39,29),(50,18),(67,14),(84,22),(94,38),(94,67),(85,83),(72,93),(48,86),(35,69)],pal)
        self.shade([(37,42),(43,28),(54,22),(71,20),(86,29),(91,40),(77,36),(55,38)],pal)
        self.line([(44,32),(53,25),(68,23),(80,28)],pal[2],1.7)
        self.shape([(38,43),(53,38),(75,37),(91,43),(89,58),(77,64),(50,61),(39,55)],INK)
        self.shade([(41,45),(56,41),(76,40),(88,45),(85,54),(74,58),(51,56),(42,52)],accent)
        self.line([(46,47),(57,44),(71,43)],accent[2],1.5)
        self.shade([(42,59),(51,62),(76,64),(88,57),(84,75),(72,86),(55,82),(44,71)],pal)
        self.line([(51,67),(73,70),(81,66)],INK,2)
        for x in (54,59,64,69,74):
            self.line([(x,71),(x-1,77)],INK,1.4)
            self.line([(x+1,71),(x,75)],pal[2],0.6)
        self.shade([(32,43),(39,41),(43,51),(43,69),(36,72),(31,62)],pal)
        self.rivet(37,50,2); self.rivet(37,64,2); self.rivet(87,38,2)
        if variant==0:
            self.shade([(44,28),(52,15),(70,11),(81,17),(66,20),(52,25)],RED)
            self.line([(52,19),(64,15),(73,16)],RED[2],1)
        elif variant==3:
            self.shade([(37,35),(29,15),(36,18),(49,30)],accent)
            self.shade([(81,24),(94,14),(98,13),(91,35)],accent)
            self.line([(34,21),(40,29)],accent[2],1)
            self.shade([(58,18),(63,9),(69,11),(73,20)],accent)
        elif variant==4:
            self.shade([(38,32),(34,16),(46,21),(51,12),(61,20),(69,9),(77,20),(91,15),(88,32)],GOLD)
            self.ellipse((61,20,70,29),accent[1],INK,1)
            self.ellipse((64,21,67,24),accent[2])
        elif variant==5:
            self.shade([(37,37),(42,22),(56,19),(51,35)],STEEL)
            self.shade([(76,21),(90,30),(94,45),(84,38)],STEEL)
            self.rect((61,25,67,37),GOLD[0])
            self.line([(64,26),(64,35)],GOLD[2],1)
        elif variant==2:
            self.shade([(35,40),(37,26),(50,17),(65,13),(80,19),(91,31),(94,40),(83,33),(66,28),(49,33)],BLUE)
            self.line([(40,32),(53,23),(69,20),(82,27)],BLUE[2],1.3)
            self.rect((60,35,67,40),GOLD[1])
            self.line([(45,49),(56,47)],BLUE[2],1)
            self.line([(70,48),(82,46)],BLUE[2],1)

def human(p,kind):
    pal=RED if kind==1 else GREEN
    p.shade([(35,48),(37,29),(48,16),(66,12),(83,20),(94,35),(94,58),(89,77),(96,89),(81,92),(69,86),(48,91),(32,79)],pal)
    p.face()
    if kind==1:
        p.shade([(35,48),(38,29),(48,17),(66,12),(83,19),(92,32),(88,44),(79,35),(65,30),(53,40),(43,48),(39,60)],RED)
        p.shade([(39,37),(50,23),(65,19),(77,23),(66,27),(54,38),(43,51),(39,65),(34,62)],RED)
        p.line([(43,33),(52,25),(65,22)],"#ffae66",1.4)
        p.line([(47,39),(56,31),(67,27)],"#ef8b57",1)
        p.shade([(82,34),(89,39),(89,58),(83,73),(80,65),(83,52)],RED)
        # Forge goggles, each lens with two reflected edges.
        p.line([(43,32),(80,22)],INK,6)
        p.line([(43,32),(80,22)],GOLD[1],3)
        for x,y in ((49,29),(75,24)):
            p.ellipse((x-9,y-8,x+9,y+8),INK)
            p.ellipse((x-7,y-6,x+7,y+6),GOLD[1],GOLD[2],1)
            p.ellipse((x-5,y-4,x+5,y+4),BLUE[0],INK,1)
            p.line([(x-3,y-2),(x+1,y-3)],BLUE[2],1.5)
    else:
        p.shade([(36,44),(39,29),(50,17),(67,15),(82,22),(88,32),(73,28),(58,35),(46,47),(41,61)],GREEN)
        p.line([(41,37),(51,24),(64,20),(77,22)],GREEN[2],1.3)
        p.shade([(35,50),(41,40),(46,44),(42,65),(49,78),(41,76),(35,63)],GREEN)
        p.line([(80,30),(87,37),(89,48)],GREEN[2],1)
        p.rivet(43,59,2)
        p.line([(72,66),(77,64)],SKIN[0],1)
    p.shade([(49,81),(58,88),(67,91),(76,84),(79,93),(65,100),(52,94)],pal)
    p.line([(53,88),(63,94),(73,90)],pal[2],1)
    for x,y in ((44,34),(48,29),(54,25),(60,21)):
        p.line([(x,y+5),(x+4,y),(x+10,y-2)],pal[2],0.8)
    if kind==1:
        p.shade([(86,40),(94,50),(91,69),(86,82),(83,75),(87,60)],RED)
        p.line([(89,49),(89,62),(86,72)],RED[2],1)
    else:
        for x,y in ((49,64),(53,66),(57,64),(75,64),(78,62)):
            p.ellipse((x,y,x+1,y+1),SKIN[0])
        p.line([(77,60),(74,68)],SKIN[0],1)
        p.line([(78,60),(75,67)],SKIN[2],0.7)

def archivist(p):
    p.shade([(29,65),(32,40),(43,21),(59,13),(80,17),(94,33),(99,59),(93,79),(99,91),(82,96),(43,93),(28,82)],BLUE)
    p.line([(34,48),(44,28),(59,19),(76,21),(89,33)],BLUE[2],1.5)
    p.shade([(43,43),(53,32),(71,29),(84,39),(87,61),(78,78),(61,86),(45,72),(39,57)],STEEL)
    p.shape([(42,46),(57,41),(74,40),(86,46),(83,57),(70,60),(48,58)],INK)
    for x,y in ((49,49),(70,47)):
        p.shape([(x,y),(x+10,y-2),(x+8,y+3),(x+2,y+4)],BLUE[2])
        p.line([(x+2,y),(x+7,y-1)],"#c0e3d5",0.8)
    p.shade([(43,59),(57,63),(72,61),(84,56),(81,73),(68,85),(52,80)],BLUE)
    for y in (65,69,73,77):
        p.line([(49,y),(62,y+3),(77,y-1)],BLUE[0],1)
    p.shade([(31,51),(40,43),(43,61),(39,79),(30,76)],BLUE)
    p.rivet(35,55,3); p.rivet(35,70,2)
    p.shade([(40,82),(53,86),(67,89),(82,80),(92,82),(84,96),(65,101),(49,94)],BLUE)
    p.line([(44,86),(60,94),(73,94),(85,86)],BLUE[2],1)

def gatekeeper(p):
    p.shade([(34,35),(43,22),(81,20),(94,32),(96,72),(85,86),(48,88),(34,74)],STEEL)
    p.shade([(39,35),(48,26),(80,26),(89,35),(84,43),(43,43)],STEEL)
    p.rect((41,42,88,57),INK)
    p.rect((46,46,81,49),GOLD[1])
    p.line([(49,46),(75,46)],GOLD[2],1)
    p.shade([(41,57),(59,60),(86,55),(88,72),(76,83),(48,78)],STEEL)
    for x in range(49,81,5):
        p.line([(x,62),(x,73)],INK,2)
        p.line([(x+1,62),(x+1,70)],STEEL[2],0.7)
    p.shade([(29,39),(39,34),(43,44),(42,73),(32,77),(28,68)],STEEL)
    p.shade([(87,34),(96,39),(100,68),(91,76),(86,67)],STEEL)
    for x in (34,93):
        p.rivet(x,45,2.5); p.rivet(x,67,2.5)
    p.rect((59,24,68,38),GOLD[0],INK)
    p.line([(63,26),(63,35)],GOLD[2],1)

def overseer(p):
    p.shade([(35,42),(39,27),(54,17),(73,16),(90,29),(95,48),(89,73),(76,89),(55,88),(40,73)],GOLD)
    p.shade([(42,42),(55,35),(78,35),(89,43),(83,62),(71,71),(50,65)],STEEL)
    p.shape([(42,44),(54,42),(64,46),(75,41),(87,43),(82,53),(69,57),(58,56),(46,52)],INK)
    p.line([(48,48),(57,49),(61,51)],GOLD[2],2)
    p.line([(70,51),(76,47),(82,47)],GOLD[2],2)
    p.shade([(61,49),(68,48),(73,67),(67,75),(61,69)],GOLD)
    p.shade([(46,59),(58,68),(66,73),(76,66),(85,57),(80,76),(66,87),(52,78)],GOLD)
    for x in (54,59,73,78): p.line([(x,69),(x-2,76)],GOLD[0],1)
    p.shade([(36,37),(31,19),(45,25),(52,13),(62,24),(69,9),(78,24),(94,17),(90,37)],GOLD)
    p.line([(39,34),(87,34)],GOLD[2],1.3)
    p.ellipse((60,24,70,33),INK,GOLD[2],1)
    p.ellipse((63,26,67,30),RED[2])

def render(kind):
    palettes=[RED,RED,BLUE,RED,GOLD,STEEL,GREEN]
    p=Plate(palettes[kind],kind+71)
    armor=[STEEL,RED,BLUE,RED,GOLD,STEEL,GREEN][kind]
    accent=[RED,GOLD,BLUE,RED,GOLD,GOLD,GREEN][kind]
    p.shoulders(armor,accent)
    if kind in (1,6): human(p,kind)
    elif kind==2: archivist(p)
    elif kind==4: overseer(p)
    elif kind==5: gatekeeper(p)
    else: p.helmet(armor,accent,kind)
    # Plate border and tiny registration marks.
    p.rect((1,1,126,126),None,INK,2)
    p.line([(4,4),(25,4)],GOLD[1],1)
    p.line([(103,123),(123,123)],GOLD[1],1)
    im=p.im.resize((128,128),Image.Resampling.LANCZOS)
    # Limit the palette for a crisp, cohesive pixel-art finish.
    return im.quantize(colors=96,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).convert("RGB")

if __name__=="__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    for i in range(7):
        render(i).save(OUT / f"portrait_{i}.png")

