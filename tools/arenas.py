"""Draw the eight 720 x 420 pixel arena maps and collision data together. Requires Pillow."""
from pathlib import Path
from math import cos, sin, tau, hypot
from random import Random
import json
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / 'assets' / 'art'
# Base, shadow, rim, light. Pillar positions are centers.
maps = [
    ('35252a 1a131e a44a2d ffab40', [(164,112),(556,112),(164,308),(556,308)]),
    ('19323b 0b1526 228892 70f9dc', [(128,210),(559,100),(559,320)]),
    ('312440 170f2a 9852bd f2aaff', [(170,132),(550,288),(128,317),(592,103)]),
    ('35302a 1a171d 9f702d ffd559', [(160,210),(560,210)]),
    ('1d3047 10142a 4774bd 99eaff', [(102,95),(102,325),(614,210),(474,91),(474,332)]),
    ('37202d 1b1022 c23c5d ff8190', [(118,160),(225,330),(495,92),(602,260)]),
    ('1d342d 101d21 538e45 c0f454', [(205,97),(515,97),(230,326)]),
    ('302d3e 161427 8272ac ffe3ad', []),
]

def mix(a,b,t):
    return tuple(round(x*(1-t)+y*t) for x,y in zip(a,b))

def rect(x,y,w,h,c):
    d.rectangle((x,y,x+w-1,y+h-1),c)

def ring(x,y,r,c,w=1):
    d.ellipse((x-r,y-r,x+r,y+r),outline=c,width=w)

def radial(x,y,r,a):
    return round(x+r*cos(a)),round(y+r*sin(a))

def poly(x,y,r,n,angle=0):
    return [radial(x,y,r,angle+i*tau/n) for i in range(n)]

def glow(x,y,r,c,strength):
    for j in range(max(0,y-r),min(420,y+r+1)):
        for i in range(max(0,x-r),min(720,x+r+1)):
            t = 1-hypot(i-x,j-y)/r
            if t>0:
                pix[i,j] = mix(pix[i,j],c,round(t*t*strength*32)/32)

def floor():
    if k in [0,3,5]:
        w,h = {0:(51,30),3:(72,72),5:(29,15)}[k]
        for j,y in enumerate(range(0,420,h)):
            for x in range(-w+(j%2*w//2 if k!=3 else 0),720,w):
                c = mix(base,shade,rng.random()*.16)
                rect(x,y,w,h,low)
                rect(x+1,y+1,w-1,h-1,high)
                rect(x+1,y+2,w-2,h-2,c)
                if k==3:
                    d.rectangle((x+4,y+4,x+w-5,y+h-5),outline=low)
                    for dx in (7,63):
                        for dy in (7,63):
                            rect(x+dx,y+dy,2,2,high)
                    for t in range(5):
                        rect(x+25,y+29+t*4,22,2,low)
                elif rng.random()<.4:
                    d.line([(x+8,y),(x+14,y+6),(x+11,y+9),(x+18,y+13)],low)
    elif k==1:
        for x in range(0,720,28):
            for y in range(-24,450,48):
                z = y+24*(x//28%2)
                d.polygon([(x-14,z-8),(x,z-16),(x+14,z-8),(x+14,z+8),(x,z+16),(x-14,z+8)],
                          mix(base,shade,rng.random()*.19),low)
                d.line([(x-12,z-8),(x,z-14),(x+12,z-8)],high)
        for y in [76,344]:
            rect(0,y-3,720,7,low)
            for x in range(0,720,9):
                rect(x,y-1,7,2,inlay)
    elif k in [2,7]:
        for y in range(0,448,20):
            for x in range(-20+20*(y//20%2),761,40):
                d.polygon(poly(x,y,20,4),mix(base,shade,rng.random()*.22),low)
                d.line([(x-17,y),(x,y-17),(x+17,y)],high)
                if k==2 and rng.random()<.25:
                    d.polygon(poly(x,y,4,4),low)
        if k==7:
            for _ in range(390):
                x,y = rng.randrange(720),rng.randrange(420)
                rect(x,y,1,1,mix(high,light,rng.random()*.4))
    else:
        for i in range(450):
            x,y = rng.randrange(720),rng.randrange(420)
            r = rng.randrange(7,41)
            d.polygon(poly(x,y,r,5,rng.random()),mix(base,shade,rng.random()*.25))
        for _ in range(108):
            x,y = rng.randrange(720),rng.randrange(420)
            for j in range(5):
                a,b = x+rng.randrange(-16,17),y+rng.randrange(3,17)
                if k==4:
                    d.line((x+1,y,a+1,b),high)
                    d.line((x,y,a,b),low)
                else:
                    d.ellipse((x,y,x+9,y+4),fill=low,outline=high)
                    d.line((x,y,a,b),low,2)
                x,y = a,b
    for _ in range(5100):
        x,y = rng.randrange(720),rng.randrange(420)
        rect(x,y,rng.choice([1,1,2,3]),1,rng.choice([high,low,base]))
    # Perimeter conduits, drainage and tiled border.
    for j in range(20):
        d.rectangle((22+j,27+j,697-j,397-j),outline=mix(shade,base,j/20))
    for j in range(24):
        d.rectangle((j,5+j,719-j,419-j),outline=[shade,low,high,shade,rim,light,rim,shade,
                      shade,high,base,base,base,low,shade,shade,low,rim,high,base,base,shade,shade,shade][j])
    for x in range(27,700,34):
        for y in [8,401]:
            rect(x,y,7,14,shade)
            rect(x+1,y,5,12,high)
            rect(x+2,y+2,3,3,rim)
    for y in range(30,392,36):
        for x in [4,702]:
            rect(x,y,14,8,shade)
            rect(x+1,y+1,12,5,high)
    for x in range(60,690,100):
        for y in (28,396):
            glow(x,y,64,rim,.62)
            rect(x-14,y-2,28,5,shade)
            rect(x-12,y-1,24,2,light)
            for j in (-8,0,8):
                rect(x+j,y-2,2,5,rim)

def seal(x,y):
    def ray(a,u,v,c,w=1):
        d.line((radial(x,y,u,a),radial(x,y,v,a)),c,w)
    if k in (0,3,7):
        for r in (68,74,99,103):
            ring(x,y,r,low,3)
            ring(x,y,r,inlay)
        for i in range(80):
            a = tau*i/80
            ray(a,78 if i%5==0 else 91,96,inlay,3 if i%5==0 else 1)
    if k==0:
        for i in range(8):
            a = i*tau/8
            d.polygon([radial(x,y,43,a-.3),radial(x,y,64,a),radial(x,y,43,a+.3)],inlay)
        for r in [23,38]:
            d.polygon(poly(x,y,r,8,tau/16),outline=inlay,width=3)
    elif k==1:
        for r in (60,68,106):
            d.polygon(poly(x,y,r,6),outline=inlay,width=2)
        for i in range(6):
            a = i*tau/6
            ray(a,69,150,inlay,3)
            ring(*radial(x,y,83,a),7,inlay,3)
            d.polygon(poly(*radial(x,y,33,a),14,6),outline=inlay,width=2)
    elif k==2:
        for r in (119,109,67,56,18):
            d.polygon(poly(x,y,r,4),outline=inlay,width=3)
        for i in range(4):
            d.polygon(poly(*radial(x,y,99,i*tau/4+tau/8),24,4),outline=inlay,width=3)
        ring(x,y,83,inlay)
    elif k==3:
        for i in range(12):
            ray(tau*i/12,36,63,inlay,10)
            ray(tau*i/12,104,126,inlay,17)
        ring(x,y,32,inlay,7)
    elif k==4:
        for i in range(6):
            a = tau*i/6
            ray(a,28,122,inlay,4)
            for r in (48,82):
                for side in (-1,1):
                    d.line([radial(x,y,r,a),radial(x,y,r+24,a+.3*side)],inlay,3)
        d.polygon(poly(x,y,34,6),outline=inlay,width=4)
    elif k==5:
        for r in (114,109,71):
            ring(x,y,r,inlay,2)
        for i in range(3):
            d.polygon(poly(x,y,107,3,i*tau/9),outline=inlay,width=2)
    elif k==6:
        for i in range(8):
            a = tau*i/8
            d.polygon([radial(x,y,12,a),radial(x,y,69,a-.32),radial(x,y,121,a),radial(x,y,69,a+.32)],outline=inlay,width=3)
        ring(x,y,81,inlay,2)
    else:
        for i in range(16):
            a = tau*i/16
            d.polygon([radial(x,y,27,a-.19),radial(x,y,143 if i%4==0 else 65,a),radial(x,y,27,a+.19)],inlay)
            ray(a,108,170,inlay)

def pillar(x,y):
    glow(x,y,78,rim,.65)
    for j,c in enumerate([shade,shade,rim,low,base,high]):
        rect(x-21+j,y-19+j,42-2*j,38-2*j,c)
    rect(x-20,y-17,40,34,shade)
    for dx in (-17,15):
        for dy in (-14,12):
            rect(x+dx,y+dy,3,3,rim)
            rect(x+dx,y+dy,2,1,light)
    if k in (0,3):
        rect(x-12,y-14,24,28,rim)
        rect(x-10,y-13,20,24,base)
        for j in range(5):
            rect(x-9,y-11+j*5,18,3,shade)
            rect(x-8,y-11+j*5,16,2,light)
        if k==3:
            for j in range(-8,10,6):
                rect(x+j,y-14,3,28,high)
    elif k in (2,4):
        for dx,dy,r in [(-9,4,8),(9,4,8),(0,-2,13)]:
            d.polygon([(x+dx-r//2,y+dy),(x+dx,y+dy-r),(x+dx+r//2,y+dy),(x+dx,y+dy+r)],rim,light)
            d.line((x+dx,y+dy-r,x+dx-2,y+dy+3),light,2)
    else:
        for r,c in [(14,rim),(11,high),(9,light),(6,rim)]:
            d.polygon(poly(x,y,r,6 if k==1 else 4),c)
        ring(x,y,3,light,2)

layouts = []
for k,(palette,centers) in enumerate(maps):
    base,shade,rim,light = [tuple(bytes.fromhex(c)) for c in palette.split()]
    low,high,inlay = mix(base,shade,.46),mix(base,light,.055),mix(base,rim,.24)
    img = Image.new('RGB',(720,420),base)
    pix = img.load()
    d = ImageDraw.Draw(img)
    rng = Random(8123+k)
    floor()
    seal(360,210)
    for x,y in centers:
        pillar(x,y)
    layouts.append([dict(x=x-21,y=y-19,w=42,h=38) for x,y in centers])
    img.save(ROOT / f'arena_{k}.png')
(ROOT/'layouts.json').write_text(json.dumps(layouts,indent=2)+'\n')
