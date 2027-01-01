"""CinderTether v2. Draw a four-frame roster and fourteen cut stones from scratch."""
from pathlib import Path
from math import cos, sin, tau
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[1] / 'assets/art'
sheet = Image.new('RGBA', (56*4,56*8))
ink, snow = '#110e1b', '#fff4cd'
palettes = [
    ('#522239','#a54231','#ff792e','#ffd35b'),
    ('#48223d','#af3c4c','#fc6956','#ffe569'),
    ('#1f2f58','#415c98','#72c6fa','#bcfff9'),
    ('#143639','#288265','#59db77','#eafa90'),
    ('#442353','#833e89','#e763ae','#ffbea7'),
    ('#24234c','#4745ae','#5ddbef','#e0faff'),
    ('#462a3c','#965838','#e69542','#fff596'),
    ('#322153','#703cc3','#c179ff','#fff187')]

def shape(pts,c,edge=ink):
    d.polygon([(x+28,y+28) for x,y in pts],fill=c,outline=edge)

def rect(x,y,w,h,c):
    d.rectangle([28+x,28+y,27+x+w,27+y+h],c)

def orb(x,y,r,c,edge=ink):
    d.ellipse([28+x-r,28+y-r,28+x+r,28+y+r],c,edge)

def gem(x,y,w,h,c):
    shape([(x-w,y),(x,y-h),(x+w,y),(x,y+h)],c)

def side(pts,c):
    shape([(sign*x,y) for x,y in pts],c)

for k,(dark,mid,hot,hi) in enumerate(palettes):
    for frame,beat in enumerate([0,1,2,1]):
        tile = Image.new('RGBA',(56,56))
        d = ImageDraw.Draw(tile)
        b = beat-1
        if k==0:  # Crowned blast furnace, riveted shoulder plates, hanging chains.
            for sign in (-1,1):
                side([(5,-6),(15,-20),(14,-11),(10,-4)],mid)
                side([(9,-7),(14,-17),(12,-9)],hi)
                rect(sign*8-4,10,9,8,ink)
                rect(sign*8-3,12,7,4,dark)
                rect(sign*8-2,15,5,1,hot)
                for y in range(1,12,4):
                    orb(sign*17,y+sign*b,2,mid)
                side([(9,-7+b),(16,-10+b),(22,-4+b),(21,3+b),(10,4+b)],dark)
                side([(9,-7+b),(16,-10+b),(22,-4+b),(12,-2+b)],hot)
                rect(16*sign-1,-4+b,2,2,hi)
                orb(sign*17,10+b*sign,5,dark)
                rect(17*sign-3,9+b*sign,7,2,hot)
            shape([(-12,-5),(12,-5),(10,11),(0,16),(-10,11)],mid)
            orb(0,6,8,dark)
            orb(0,6,6,hot)
            rect(-4,4-b,9,5+b,hi)
            for x in [-4,-1,2,5]: rect(x,1,1,11,ink)
            shape([(-9,-13),(-4,-10),(0,-19-b),(4,-10),(9,-13),(8,-2),(0,2),(-8,-2)],dark)
            shape([(-9,-14),(-4,-10),(0,-20-b),(4,-10),(9,-14),(7,-7),(-7,-7)],hot)
            gem(0,-12,3,5,hi)
            rect(-7,-6,15,4,ink)
            for sign in (-1,1):
                rect(sign*4-2,-5,5,2,hi)
            rect(0,-5,1,5,hot)
        elif k==1:
            for sign in [-1,1]:
                side([(4,-4),(11,-6-b),(8,2),(10,8+b),(3,4)],hot)
            orb(0,1,8,dark)
            orb(0,2,6,mid)
            rect(-1,-10,3,5,ink)
            gem(b,-10,3,3,hi)
            gem(0,2,4,5,hi)
            rect(-1,1,3,3,snow)
        elif k==2:
            for sign in [-1,1]:
                side([(3,-4),(12,-10+b),(9,4),(2,9)],mid)
                rect(8*sign,-6+b,1,6,hot)
            gem(0,-1,8,10,dark)
            rect(-5,-3,11,3,ink)
            rect(-3+b,-2,7,1,hi)
            rect(-2,3,5,10-b,ink)
            rect(-1,3,3,8-b,hot)
        elif k==3:
            for sign in [-1,1]:
                for j in range(3):
                    side([(2,j*3-4),(14-j,-10+j*6-b),(10-j,j*5),(2,6)],mid if j!=1 else hot)
            gem(0,0,8,12,dark)
            gem(0,0,6,9,mid)
            rect(-4,-1,9,3,hi)
            rect(-1,-4,3,9,hi)
        elif k==4:
            for j in range(4):
                a = j*tau/4+frame*tau/16
                shape([(round(r*cos(a+t)),round(r*sin(a+t))) for r,t in [(5,-.5),(14,0),(8,.5),(5,.4)]],hot)
            orb(0,0,7,mid)
            orb(0,0,5,dark)
            gem(0,0,3,4,hi)
        elif k==5:
            for j in range(10):
                a = (j+frame/4)*tau/10
                gem(round(19*cos(a)),round(17*sin(a)),3,5,hot if j%2 else mid)
            for sign in [-1,1]:
                side([(4,-5),(16,-11),(9,8),(12,15+b),(2,11)],mid)
            gem(0,b,13,20,mid)
            gem(0,b,10,17,hot)
            gem(0,b,8,14,dark)
            orb(0,b,6,hi)
            gem(b,0,3,6,ink)
            rect(b,-3,1,4,snow)
        elif k==6:
            for sign in [-1,1]:
                side([(3,-9),(21,-12),(24,1),(14,6),(8,1)],mid)
                rect(16*sign-4,-7,9,3,hot)
                rect(16*sign-3,-3,7,1,hi)
                rect(17*sign-3,2,7,10,ink)
                rect(17*sign-6,5+sign*b*2,13,12,ink)
                rect(17*sign-5,6+sign*b*2,11,7,mid)
                rect(17*sign-5,14+sign*b*2,11,2,hi)
            shape([(-12,-7),(12,-7),(10,13),(0,18),(-10,13)],dark)
            for j in range(3):
                shape([(-9,1+j*4),(0,5+j*4),(9,1+j*4),(8,5+j*4),(0,9+j*4),(-8,5+j*4)],hot)
            rect(-10,-16+b,21,15,ink)
            rect(-9,-15+b,19,7,mid)
            rect(-9,-14+b,19,2,hi)
            rect(-6,-6+b,13,2,hot)
            rect(-1,-6+b,3,2,snow)
        else:
            for sign in [-1,1]:
                for j in range(3):
                    side([(5,-6+j*4),(25-3*j,-18+j*8+b*2),(17-2*j,-3+j*7+b),(7,8)],hot if j==1 else mid)
                side([(3,-6),(13,-19),(11,-5),(6,0)],hi)
            shape([(-12,-5),(0,-13),(12,-5),(8,10),(0,20+b),(-8,10)],dark)
            gem(0,0,9,14,mid)
            rect(-7,-5,15,4,ink)
            rect(-5,-4,11,2,hi)
            shape([(2,-1),(-6,8),(-1,8),(-3,16),(6,4),(1,4)],hi)
            gem(0,-13+b,4,7,hot)
        sheet.paste(tile,(frame*56,k*56))
sheet.save(root/'roster.png')

stones = Image.new('RGBA',(18*14,18))
for i,color in enumerate(['#86e0ac','#eaa15a','#6ecfff','#ff6581','#ffe259','#9be0de','#d76cff',
                          '#82ff66','#faaeff','#fc6e35','#e7efc5','#4fa9ff','#ff394d','#ffc951']):
    tile = Image.new('RGBA',(56,56))
    d = ImageDraw.Draw(tile)
    rgb = bytes.fromhex(color[1:])
    dark, mid = [tuple(int(v*t) for v in rgb) for t in (.31,.65)]
    n = 4+i%5
    for radius,c in [(8,dark),(6,mid),(4,color)]:
        shape([(round(radius*cos(t*tau/n+i*.6)),round(radius*sin(t*tau/n+i*.6))) for t in range(n)],c)
    if i%3==0: gem(0,0,2,4,snow)
    elif i%3==1: orb(0,0,2,ink)
    else:
        rect(-2,-1,5,2,ink)
        rect(-1,-2,2,5,ink)
    rect(-3,-4,3,1,snow)
    stones.paste(tile.crop((19,19,37,37)),(18*i,0))
stones.save(root/'gems.png')
