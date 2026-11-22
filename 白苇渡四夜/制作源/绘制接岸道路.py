"""Paint each walkable connector on the same pixel grid as the regional ground."""

from math import ceil, floor, hypot, sin
from pathlib import Path
import re

from 绘制整合地表 import Ink, UNIT, lua_outline, noise, raise_at, rgb, tone
from 原场景坐标 import PLACEMENT, anchor_height, projected_outlines


GAME = Path(__file__).resolve().parent.parent / "game"
CONFIG = (GAME / "config" / "land_world.lua").read_text(encoding="utf-8")
AREAS = {name:tuple(map(int,(x,y,z))) for name,x,y,z in
         re.findall(r'(\w+)=\{(-?\d+),(-?\d+),(-?\d+),"',CONFIG.split("roads=",1)[0])}
ATLAS = (GAME / "atlas.lua").read_text(encoding="utf-8")
RISES = {key:int(re.search(r"A\."+key+r"\s*=\s*\{[\s\S]+?rise=(\d+)",ATLAS).group(1))
         for key in AREAS if key != "home"}


def pair(config,key):
    return tuple(map(int,re.search(key+r"=\{(-?\d+),(-?\d+)\}",config).groups()))


def corner_path(waypoints):
    curve=[waypoints[0]]
    for a,b,c in zip(waypoints,waypoints[1:],waypoints[2:]):
        before,after=hypot(a[0]-b[0],a[1]-b[1]),hypot(c[0]-b[0],c[1]-b[1])
        radius=min(37,before*.32,after*.32)
        u=[round(b[i]+(a[i]-b[i])*radius/before,2) for i in range(2)]
        v=[round(b[i]+(c[i]-b[i])*radius/after,2) for i in range(2)]
        for i in range(6):
            t=i/5
            curve.append(tuple(round((1-t)**2*u[k]+2*t*(1-t)*b[k]+t*t*v[k],2) for k in range(2)))
    curve.append(waypoints[-1])
    return curve


def endpoints(key,p):
    x,y,z=AREAS[key]
    height=anchor_height(key,*p) if key in PLACEMENT else raise_at(p[1],RISES[key])
    return (p[0]+x,p[1]+y), z+height


def recipes():
    rules=CONFIG.split("roads=",1)[1].split("ferries=",1)[0]
    for block in re.split(r'(?=\{a=")',rules)[1:]:
        a,b=re.search(r'a="(\w+)",b="(\w+)"',block).groups()
        start,z0=endpoints(a,pair(block,"from"))
        finish,z1=endpoints(b,pair(block,"to"))
        width=int(re.search(r"width=(\d+)",block).group(1))
        kind=re.search(r'kind="(\w+)"',block).group(1)
        mids=re.search(r"bend=(\{\{[^\n]*?\}\})",block).group(1)
        vertices=[tuple(map(int,uv)) for uv in re.findall(r"\{(-?\d+),(-?\d+)\}",mids)]
        level_ends=pair(block,"levelEnds") if "levelEnds=" in block else None
        yield a,b,width,kind,corner_path([start,*vertices,finish]),z0,z1,level_ends


def grid_path(curve,z0,z1,level_ends):
    spans=[0.]
    for a,b in zip(curve,curve[1:]):
        spans.append(spans[-1]+hypot(a[0]-b[0],a[1]-b[1]))
    def elevation(s):
        t=s/spans[-1]
        if level_ends:
            start,finish=level_ends
            t=max(0,min(1,(s-start)/(spans[-1]-start-finish)))
            t=t*t*(3-2*t)
        return z0+(z1-z0)*t

    if level_ends:
        # Sample the slope between the control points as well as at the bends.
        samples=[(curve[0],0.)]
        for a,b,start,end in zip(curve,curve[1:],spans,spans[1:]):
            steps=ceil((end-start)/4)
            for i in range(1,steps+1):
                t=i/steps
                samples.append(((a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t),start+(end-start)*t))
    else:
        samples=zip(curve,spans)
    return [(x/UNIT,(y*.81+elevation(s))/UNIT,s/UNIT) for (x,y),s in samples]


def coverage(nodes,width):
    radius=width/UNIT
    left=floor(min(p[0] for p in nodes)-radius-12)
    bottom=floor(min(p[1] for p in nodes)-radius-16)
    right=ceil(max(p[0] for p in nodes)+radius+12)
    top=ceil(max(p[1] for p in nodes)+radius+8)
    cols,rows=right-left,top-bottom
    samples={}
    for (a,b,start),(c,d,finish) in zip(nodes,nodes[1:]):
        dx,dy=c-a,(d-b)/.81
        length=hypot(dx,dy)
        tx,ty=dx/length,dy/length
        for y in range(floor(min(b,d)-radius-5),ceil(max(b,d)+radius+6)):
            for x in range(floor(min(a,c)-radius-5),ceil(max(a,c)+radius+6)):
                nx,ny=x+.5-a,(y+.5-b)/.81
                q=max(0,min(length,nx*tx+ny*ty))
                sep=hypot(nx-q*tx,ny-q*ty)
                along=start+(finish-start)*q/length
                flared=2.7*max(0,1-min(along,nodes[-1][2]-along)/14)
                lip=radius-.38+(noise(x//3,y//3)-.5)*1.24+flared
                if sep>lip: continue
                k=(x-left,y-bottom)
                if k not in samples or sep<samples[k][0]:
                    sign=1 if nx*ty-ny*tx>0 else -1
                    samples[k]=(sep,along,sep*sign)
    return samples,(left,bottom,cols,rows)


STONE=(0x746979,0x867984,0x7b6f82,0x8d808d,0x6d6478,0x8b7a85)
WOOD=(0x765247,0x865e4b,0x997052,0x936751,0x795447,0x9c7257)


def material(kind,world_x,world_y,s,lateral,sep,radius):
    wood=kind in ("boardwalk","drawbridge")
    stairs=kind=="stairs"
    dirt=kind=="trail"
    plank=5.0 if wood else 4.65 if stairs else 7.7
    step=s+.46*sin(lateral*.52)+.41*sin(s*.13)
    row=floor(step/plank)
    along=step%plank
    column_step=24 if wood else 8.4
    cross=lateral+row%3*2.6+.86*sin(s*.43)
    column=floor(cross/column_step)
    seam=cross%column_step
    grain=noise(world_x//2,world_y//2)
    choice=int(noise(row+101,column+109)*6)%6
    if dirt and (sep>radius*.60 or (row+column*2)%7==0):
        c=rgb((0x505044,0x5b554b,0x655b50,0x5a5949,0x535344,0x615949)[choice])
    else:
        c=rgb((WOOD if wood else STONE)[choice])
    if along<.71 or seam < (.54 if wood else .71):
        c=tone(c,-26 if stairs or wood else -19)
    elif along<1.49:
        c=tone(c,14 if wood or stairs else 10)
    elif grain>.76 and (world_y+row)%7==0:
        c=tone(c,7)
    if sep>radius-2.25:
        if not wood and noise(world_x//5,world_y//4)>.49:
            c=rgb((0x4a5041,0x5e5f49,0x6d6950)[(world_x//4+world_y//3)%3])
        elif sep>radius-1:
            c=tone(c,-20)
    return c


def overlay_supports(canvas,nodes,box,width,wood):
    left,bottom,_,_=box
    previous=-31
    for (a,b,start),(c,d,finish) in zip(nodes,nodes[1:]):
        place=max(start+4,previous+31)
        while place+4<finish or (place<finish and finish-start<10):
            t=(place-start)/max(.1,finish-start)
            x,y=round(a+(c-a)*t)-left,round(b+(d-b)*t)-bottom
            if wood:
                # Twin pilings below each deck. Their foot is buried in the darker water.
                for dx in (-5,5):
                    canvas.rect(x+dx-1,y-12,4,12,rgb(0x342e3c))
                    canvas.rect(x+dx,y-10,1,9,rgb(0x715048))
            else:
                w=round(width*.34)
                canvas.shape([(x-w-1,y-10),(x-w+2,y-15),(x+w-3,y-15),
                              (x+w+2,y-10),(x+w,y-2),(x-w,y-2)],rgb(0x413b50))
                for k in range(-w+4,w-1,4):
                    canvas.rect(x+k,y-12,1,8,rgb(0x55495e))
            previous=place
            place+=31


def paint(a,b,width,kind,curve,z0,z1,level_ends):
    nodes=grid_path(curve,z0,z1,level_ends)
    sampled,box=coverage(nodes,width)
    left,bottom,cols,rows=box
    canvas=Ink(cols,rows)
    wood=kind in ("boardwalk","drawbridge")
    overlay_supports(canvas,nodes,box,width,wood)
    for x in range(cols):
        lip=None
        for y in range(rows-1,-1,-1):
            pixel=sampled.get((x,y))
            if pixel:
                lip=y
                sep,s,lateral=pixel
                c=material(kind,x+left,y+bottom,s,lateral,sep,width/UNIT)
                if (x,y-1) not in sampled:
                    c=tone(c,13)
                canvas.put(x,y,c)
            elif lip is not None:
                h=lip-y
                reach=(4 if wood else 6)+floor(noise((x+left)//5,lip+bottom)*3)
                if h <= reach:
                    base=rgb(0x644536 if wood else 0x4c4357)
                    c=tone(base,-h*2+(noise((x+left)//4,h)-.5)*14)
                    if (x+left+lip//5)%6==0: c=tone(c,-13)
                    if h==1: c=tone(c,11)
                    if h==reach: c=rgb(0x2a3445)
                    canvas.put(x,y,c)
    name="walk-"+a+"-"+b
    canvas.png(name)
    return name,curve,(left*UNIT,bottom*UNIT,cols*UNIT),{(x+left,y+bottom) for x,y in sampled}


def contains(shape,x,y):
    hit=False
    for (a,b),(c,d) in zip(shape,shape[1:]+shape[:1]):
        if (b>y)!=(d>y) and x<(c-a)*(y-b)/(d-b)+a: hit=not hit
    return hit


def islands():
    shores=(GAME/"config"/"coasts.lua").read_text(encoding="utf-8")
    output={}
    for key,(u,v,z) in AREAS.items():
        if key in PLACEMENT:
            shapes=projected_outlines(key)
        else:
            shapes=[[(x,y*.81+raise_at(y,RISES[key])) for x,y in lua_outline(shores,"C."+key)]]
        output[key]=[[((u+x)/UNIT,(v*.81+z+y)/UNIT) for x,y in shape] for shape in shapes]
    return output


def verify(roads):
    land=islands()
    for i,(a,b,name,mask) in enumerate(roads):
        for u,v,other,other_mask in roads[i+1:]:
            together={a,b}&{u,v}
            visible=[(x,y) for x,y in mask&other_mask if not any(contains(shape,x,y) for key in together for shape in land[key])]
            assert not visible,f"{name} overlaps {other} by {len(visible)} pixels outside their shared bank, first {visible[:1]}"
        for key,polygons in land.items():
            if key in (a,b): continue
            found=[]
            for shape in polygons:
                lx,ly=min(p[0] for p in shape),min(p[1] for p in shape)
                rx,ry=max(p[0] for p in shape),max(p[1] for p in shape)
                found.extend((x,y) for x,y in mask if lx<=x<=rx and ly<=y<=ry and contains(shape,x,y))
            assert not found,f"{name}: {len(found)} road pixels are hidden by {key}, first {found[:1]}"


def main():
    metadata,roads=[],[]
    for a,b,w,kind,curve,z0,z1,level_ends in recipes():
        name,path,(x,y,width),top=paint(a,b,w,kind,curve,z0,z1,level_ends)
        coords=",".join("{%g,%g}"%p for p in path)
        metadata.append(f'  ["{a}:{b}"]={{path={{{coords}}},file="{name}",x={x},y={y},width={width}}},')
        roads.append((a,b,name,top))
    verify(roads)
    (GAME/"config"/"road_art.lua").write_text("return {\n"+"\n".join(metadata)+"\n}\n",encoding="utf-8")
    print(f"Painted {len(roads)} matched road textures. No overlaps outside shared banks or hidden third-area crossings.")


if __name__ == "__main__":
    main()
