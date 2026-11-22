"""Project the preserved scene layers and outlines onto the campaign map."""

from pathlib import Path
import re


GAME=Path(__file__).resolve().parent.parent/"game"
SOURCE=(GAME/"reference_map.lua").read_text(encoding="utf-8")
HOME=(GAME/"reference/home.lua").read_text(encoding="utf-8")
QUARRY=(GAME/"reference/quarry.lua").read_text(encoding="utf-8")
LANDINGS=(GAME/"reference/landings.lua").read_text(encoding="utf-8")
SCALE=float(re.search(r"local scale=(\d+\.\d+)",SOURCE).group(1))
SX,SY,SZ=14.5*SCALE,10.8*SCALE/.81,12*SCALE
PLACEMENT={k:tuple(map(float,p)) for k,*p in re.findall(
    r"(home|quarry)=\{(\d+),(\d+),([\d.]+)\}",SOURCE)}


def ring(text):
    values=list(map(float,re.findall(r"-?(?:\d+(?:\.\d+)?|\.\d+)",text)))
    return list(zip(values[::2],values[1::2]))


def outlines(key):
    if key=="home":
        body=HOME.split("local shores",1)[1].split("local footprints",1)[0]
        return [(ring(text),level) for text,level in zip(re.findall(r"\{([^{}]+)\}",body),(1,2.45,1.04))]
    return [(ring(re.search(r"Q\."+name+r"\s*=\s*\{([^}]+)",QUARRY).group(1)),level)
            for name,level in (("floor",1.1),("shelf",2.63),("lookout",2.63))]


def projected_outlines(key):
    bx,by,base=PLACEMENT[key]
    original=[[(bx+x*SX,.81*(by+y*SY)+(level-base)*SZ) for x,y in outline]
              for outline,level in outlines(key)]
    return original+[[(x,.81*y) for x,y in outline] for area,_,outline,_ in landings() if area==key]


def landings():
    pairs=r"\{((?:\s*\{[^{}]+\}\s*,?)+)\}"
    for area,name,outline,trail in re.findall(
        rf'area="(\w+)",name="([\w-]+)",\s*outline={pairs},\s*trail={pairs}',LANDINGS):
        yield area,name,ring(outline),ring(trail)


def contains(shape,x,y):
    hit=False
    for (u,v),(a,b) in zip(shape,shape[1:]+shape[:1]):
        if (v>y)!=(b>y) and x<(a-u)*(y-v)/(b-v)+u:
            hit=not hit
    return hit


def anchor_height(key,x,y):
    bx,by,base=PLACEMENT[key]
    u,v=(x-bx)/SX,(y-by)/SY
    if key=="quarry":
        upper=any(contains(r,u,v) for r,_ in outlines(key)[1:]) or (-28.42<=u<=-23.85 and 8.34<=v<=9.8)
        return (2.63-base)*SZ if upper else 0
    if contains(outlines(key)[1][0],u,v):
        return (2.45-base)*SZ
    if 16.7<u<22 and abs(v+2.17)<=1.05:
        return .04*SZ
    return 0
