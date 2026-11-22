"""Build the campaign's ground, banks and water at two world units per pixel."""

from math import ceil, floor, hypot, sin
from pathlib import Path
import random
import re
import struct
import zlib


ROOT = Path(__file__).resolve().parent.parent / "game"
OUT = ROOT / "assets" / "integrated"
WIDTH, HEIGHT, UNIT = 580, 280, 2
INK = 0x292739


def rgb(value):
    return (value >> 16, value >> 8 & 255, value & 255, 255)


def tone(c, value):
    return tuple(max(0,min(255,int(k+value))) for k in c[:3])+(c[3],)


def noise(x,y):
    return ((x*2339 ^ y*18911 ^ (y*x*49)) & 1023)/1023


class Ink:
    def __init__(self,w=WIDTH,h=HEIGHT):
        self.w,self.h = w,h
        self.pixels = bytearray(w*h*4)

    def put(self,x,y,c):
        if 0<=x<self.w and 0<=y<self.h:
            i = (y*self.w+x)*4
            self.pixels[i:i+4] = bytes(c)

    def rect(self,x,y,w,h,c):
        a,b = max(0,x),min(self.w,x+w)
        if b<=a:
            return
        row = bytes(c)*(b-a)
        for v in range(max(0,y),min(self.h,y+h)):
            i = (v*self.w+a)*4
            self.pixels[i:i+len(row)] = row

    def shape(self,pts,c):
        edges = list(zip(pts, pts[1:]+pts[:1]))
        for y in range(max(0,min(p[1] for p in pts)),min(self.h,max(p[1] for p in pts)+1)):
            hits = sorted(x+(xx-x)*(y+.5-yy)/(yyy-yy) for (x,yy),(xx,yyy) in edges if (yy>y+.5)!=(yyy>y+.5))
            for a,b in zip(hits[::2],hits[1::2]):
                l,r = ceil(a-.5),ceil(b-.5)
                self.rect(l,y,r-l,1,c)

    def png(self,name):
        def chunk(key,data):
            payload=key+data
            return struct.pack(">I",len(data))+payload+struct.pack(">I",zlib.crc32(payload))
        head=struct.pack(">IIBBBBB",self.w,self.h,8,6,0,0,0)
        lines=b"".join(b"\0"+self.pixels[i:i+self.w*4] for i in range((self.h-1)*self.w*4,-1,-self.w*4))
        (OUT/(name+".png")).write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",head)+
                                       chunk(b"IDAT",zlib.compress(lines,9))+chunk(b"IEND",b""))


def lua_outline(code,name):
    m=re.search(r"\b"+name+r"\s*=\s*\{(\{[\s\S]*?\})\s*\}",code)
    return [tuple(map(int,p)) for p in re.findall(r"\{(-?\d+),\s*(-?\d+)\}",m.group(1))]


def raise_at(y,rise):
    return rise*max(0,min(1,(y-218)/72))


def at(x,y,rise):
    return round(x/UNIT),round((.81*y+raise_at(y,rise))/UNIT)


PALETTES = {
    "grass":(0x343b36,0x424a3d,0x4b5140,0x555644,0x65604f),
    "quarry":(0x3e3d47,0x494651,0x534e56,0x61555e,0x6e605f),
    "stone":(0x353545,0x414151,0x504c5c,0x595363,0x675d6b),
    "marsh":(0x273f43,0x304a49,0x3b5452,0x465650,0x535a4d),
    "sand":(0x434048,0x4f494c,0x5e5452,0x6d6059,0x79695c),
    "salt":(0x3f4251,0x4c5260,0x565e68,0x686971,0x76777c),
}


# Route styling follows the campaign anchors. Coordinates use the source room's world plane.
LAYOUT = {
    "village_home":("grass",[(111,319,163,281,225,213,310,204,400,201,508,197,619,199),
        (425,202,482,228),(491,196,530,161),(260,202,260,249),(843,196,905,189,956,212,944,241)]),
    "quarry":("quarry",[(56,196,140,194,210,178,306,242,438,226,468,277,536,318,626,332,700,344),
        (211,255,213,352,273,376,357,394,354,446),(536,318,562,377,613,376)]),
    "village":("marsh",[(53,200,164,201,265,217,360,224,429,244,569,290,691,350),
        (254,222,254,265),(357,226,357,340),(223,211,169,233,116,273,78,324),
        (459,255,514,277),(562,290,625,259,633,185)]),
    "gate":("stone",[(377,52,376,95,374,176,380,217,380,359,377,387),
        (377,188,247,206,174,253,239,336,347,356),(381,192,517,220,618,300,690,389)]),
    "salt":("salt",[(51,189,153,183,273,173,350,239,483,227,609,289,710,333),
        (317,216,298,282,220,315)]),
    "reeds":("marsh",[(51,198,168,229,291,241,322,245,393,243,489,226,536,213,626,239,704,335),
        (532,214,552,167,554,120)]),
    "wreck":("sand",[(56,184,157,180,239,178,348,190,532,178,579,237,591,305,611,333,695,385),
        (347,190,376,246,391,354,480,367,552,357),(347,190,345,143,326,106),
        (579,237,625,231,696,234)]),
    "granny":("grass",[(368,65,369,174,397,225,375,289,405,341)]),
    "cliff":("stone",[(365,54,365,146,365,220,381,285,381,360,381,449),
        (376,288,469,311,565,279)]),
    "temple":("stone",[(374,53,374,153,376,223,380,283,380,375),
        (377,145,239,170,178,261,240,346,376,359),(380,171,519,181,590,234,602,321,688,376)]),
    "tower":("stone",[(376,59,376,175,374,238,367,286,434,326,529,329)]),
    "seawall":("stone",[(57,184,145,190,233,207,278,235,413,243,540,244,633,256),
        (278,234,278,271),(414,243,414,270),(541,244,541,268)]),
}


def coast_edge(poly):
    pts=[]
    for (x,y),(xx,yy) in zip(poly,poly[1:]+poly[:1]):
        length=max(1,hypot(xx-x,yy-y))
        steps=max(1,round(length/9))
        for t in range(steps):
            jitter=(noise(x+t,y)-.5)*3.9 if t else 0
            pts.append((round(x+(xx-x)*t/steps+(yy-y)*jitter/length),
                        round(y+(yy-y)*t/steps-(xx-x)*jitter/length)))
    return pts


def build_mask(rings,rise):
    canvas=Ink()
    for ring in rings:
        canvas.shape(coast_edge([at(x,y,rise) for x,y in ring]),rgb(0xffffff))
    return canvas.pixels[3::4]


def dseg(x,y,a,b):
    vx,vy=b[0]-a[0],b[1]-a[1]
    t=max(0,min(1,((x-a[0])*vx+(y-a[1])*vy)/max(1,vx*vx+vy*vy)))
    return hypot(x-a[0]-t*vx,y-a[1]-t*vy)


def slab(art,x,y,w,h,c):
    art.shape([(x,y+1),(x+2,y),(x+w-2,y),(x+w,y+2),(x+w-1,y+h-1),
               (x+w-3,y+h),(x+1,y+h),(x,y+h-1)],tone(c,-16))
    art.rect(x+1,y+2,w-2,h-3,c)
    art.rect(x+2,y+h-1,w-4,1,tone(c,22))
    art.rect(x+3,y+2,2,1,tone(c,-12))
    if noise(x,y)>.73:
        art.put(x+w-3,y+3,tone(c,13))


def draw_room(name,rings,rise,deck=None,trail_layer=False):
    mat,paths=LAYOUT[name]
    swatches=PALETTES[mat]
    rng=random.Random(882+sum(map(ord,name)))
    top,face=Ink(),Ink()
    mask=build_mask(rings,rise)
    board=build_mask([deck],rise) if deck else b""
    segs=[]
    for p in paths:
        projected=[at(x,y,rise) for x,y in zip(p[::2],p[1::2])]
        segs.extend(zip(projected,projected[1:]))
    road=bytearray(WIDTH*HEIGHT)
    radius=9 if name in ("cliff","reeds","tower","granny") else 12
    for a,b in segs:
        for y in range(max(1,min(a[1],b[1])-radius-2),min(HEIGHT-1,max(a[1],b[1])+radius+3)):
            for x in range(max(1,min(a[0],b[0])-radius-2),min(WIDTH-1,max(a[0],b[0])+radius+3)):
                index=y*WIDTH+x
                if mask[index]:
                    shade=radius+noise(x//3,y//3)*1.3-dseg(x,y,a,b)
                    road[index]=max(road[index],max(0,int(shade)))
    for x in range(2,WIDTH-2):
        lip=None
        height=(13 if name in ("cliff","tower","temple","seawall") else 9)+int(noise(x//12,1)*5)
        for y in range(HEIGHT-2,1,-1):
            k=y*WIDTH+x
            if mask[k]:
                lip=y
                patch=sin(x*.083+y*.073)+.68*sin(x*.162-y*.081)+.45*sin(x*.31+y*.14)
                step=max(0,min(4,int(patch+2.1)))
                c=tone(rgb(swatches[step]),int((noise(x//2,y//2)-.5)*6))
                if mat=="marsh" and not (board and board[k]):
                    wet=(name=="village" and y<96) or (name in ("reeds","wreck") and y<83)
                    if wet:
                        c=tone(rgb((0x263f48,0x304b52,0x34545a,0x3e5760,0x405b60)[step]),int(noise(x//2,y)*6))
                if road[k] and not (board and board[k]):
                    c=tone(rgb(0x58515e if mat!="marsh" else 0x465459),(noise(x//2,y//2)-.5)*10)
                if name=="salt" and 181<x<337 and 51<y<99 and not road[k]:
                    border=min((x-181)%37,36-(x-181)%37,(y-51)%24,23-(y-51)%24)
                    c=tone(rgb(0x7f787c if border<2 else 0x465c6c),int(noise(x//4,y)*9))
                if board and board[k]:
                    # Use the same wet wood tones and shorter boards as the piers.
                    row, grain = divmod(y, 5)
                    span, end = divmod(x + row*11, 23)
                    plank = (0x785946,0x82614d,0x89664e,0x765648,0x936f54)
                    c=rgb(plank[int(noise(span,row)*len(plank))])
                    if not board[k-WIDTH] or not board[k+WIDTH]:
                        c=rgb(0x59463f)
                    elif grain==0 or end==0:
                        c=tone(c,-23)
                    elif grain==4:
                        c=tone(c,13)
                    elif (grain==1 or grain==3) and end in (2,21):
                        c=rgb(0x4d3d3c)
                    elif (end+5*row+3*grain)%19<4:
                        c=tone(c,int((noise(span,grain)-.65)*16))
                if not mask[k-WIDTH]:
                    c=tone(c,17)
                    if board and board[k]: c=rgb(0xa67b58)
                top.put(x,y,c)
            elif lip is not None and 0<lip-y<=height:
                d=lip-y
                col=x//14
                slit=(x+int((noise(col,5)-.5)*d*.42))%14
                body=rgb((0x42384d,0x484154,0x594b61,0x615368,0x4e465c)[int(noise(col,6)*5)%5])
                offset=17-d//4 if d<=2 or slit in (2,3) else -18 if slit<2 or d>=height-1 else (noise(x//2,y//3)-.5)*7
                face.put(x,y,tone(body,offset-int(d*.40)))
    for j,y in enumerate(range(4,HEIGHT-5,6)):
        for x in range(5+j%2*4,WIDTH-10,9):
            xx,yy=x+rng.randrange(-2,3),y+rng.randrange(-1,2)
            k=yy*WIDTH+xx
            if road[k] < 2 or (board and board[k]) or not mask[k+WIDTH*4+4]:
                continue
            if road[k]<4 and rng.random()<.33: continue
            c=rgb(rng.choice((0x746d80,0x827688,0x8e808f,0x726979,0x8d7b82,0x7e7180)))
            if mat=="marsh": c=tone(c,-12)
            slab(top,xx-3,yy-2,rng.randrange(6,10),rng.randrange(4,7),c)
    for _ in range(3700):
        x,y=rng.randrange(1,WIDTH-6),rng.randrange(1,HEIGHT-5)
        k=y*WIDTH+x
        if not mask[k] or not mask[k+WIDTH*3+5] or road[k] or (board and board[k]):
            continue
        c=rgb(rng.choice((0x657054,0x5d6052,0x70655f,0x42483d,0x746d53)))
        if mat in ("stone","quarry"):
            c=tone(rgb(swatches[rng.randrange(5)]),rng.randrange(-12,17))
        if rng.random()>.92:
            slab(top,x,y,rng.randrange(5,8),rng.randrange(4,6),c)
        else:
            top.rect(x,y,rng.randrange(1,5),1,c)
            if rng.random()>.7: top.rect(x+1,y+1,2,1,tone(c,6))
    top.png("ground-"+name)
    face.png("bank-"+name)
    if trail_layer:
        trail=Ink()
        for index,strength in enumerate(road):
            if strength and mask[index]:
                offset=index*4
                trail.pixels[offset:offset+3]=top.pixels[offset:offset+3]
                trail.pixels[offset+3]=min(255,strength*37)
        trail.png("trail-"+name)


def water():
    rng=random.Random(721)
    sea=Ink(380,260)
    for y in range(sea.h):
        for x in range(sea.w):
            tide=2.4*sin(x*.019+y*.137)+1.8*sin(x*.063-y*.210)+2*sin(x*.025+y*.451)+2*sin(x*.013+y*.073)
            v=tide+noise(x//2,y)*1.6
            sea.put(x,y,(round(8+v*.35),round(20+v*.85),round(41+v*1.3),255))
    for i in range(4700):
        x,y=rng.randrange(sea.w),rng.randrange(sea.h)
        width=rng.randrange(1,9)+(rng.randrange(3,15) if i%20==0 else 0)
        k=(y*sea.w+x)*4
        for dx in range(min(width,sea.w-x)):
            power=(.40+.60*sin((1+dx)*3.14/(width+1)))*((i*23)%15+3)
            for c,m in enumerate((.34,.85,1.28)):
                sea.pixels[k+4*dx+c]=min(255,round(sea.pixels[k+4*dx+c]+power*m))
    sea.png("sea-wide")


def main():
    OUT.mkdir(parents=True,exist_ok=True)
    coasts=(ROOT/"config"/"coasts.lua").read_text(encoding="utf-8")
    atlas=(ROOT/"atlas.lua").read_text(encoding="utf-8")
    for name in LAYOUT:
        if name in ("village_home","quarry"): continue
        rise=int(re.search(r"A\."+name+r"\s*=\s*\{[\s\S]*?rise=(\d+)",atlas).group(1))
        draw_room(name,[lua_outline(coasts,"C."+name)],rise,lua_outline(coasts,"C.villageDeck") if name=="village" else None)
    water()
    print("10 split banks and ground surfaces, plus shared tileable water.")


if __name__=="__main__":
    main()
