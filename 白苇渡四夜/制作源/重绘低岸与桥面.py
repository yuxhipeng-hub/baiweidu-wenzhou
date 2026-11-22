"""Bake the low landings and the original tide bridge's independent reveal panels."""

import math
import re

from PIL import Image, ImageChops

from 原场景坐标 import GAME, PLACEMENT, SCALE, SX, landings
from 绘制整合地表 import LAYOUT, draw_room


def draw_landings():
    for area,name,outline,trail in landings():
        assert len(trail)>=2,name
        LAYOUT[name]=("grass",[tuple(int(value) for p in trail for value in p)])
        draw_room(name,[outline],0,trail_layer=True)


def slice_tide_bridge():
    room=(GAME/"room.lua").read_text(encoding="utf-8")
    start,finish,count=map(int,re.search(
        r"bridge=\{start=(\d+),finish=(\d+),[^\n]*?segments=(\d+)\}",room).groups())
    assets=GAME/"assets"/"reference"
    with Image.open(assets/"stone-open.png") as texture:
        source=texture.convert("RGBA")
    origin=PLACEMENT["home"][0]+5.6*SX-320*SCALE
    span=(finish-start)/count
    columns=[math.floor((start+i*span-origin)/SCALE) for i in range(count+1)]
    assert columns[0]<=source.getbbox()[0] and source.getbbox()[2]<=columns[-1]
    merged=Image.new("RGBA",source.size)
    for i,(left,right) in enumerate(zip(columns,columns[1:]),1):
        bounds=(left,0,right,source.height)
        strip=source.crop(bounds)
        panel=Image.new("RGBA",source.size)
        panel.paste(strip,(left,0))
        panel.save(assets/f"stone-open-{i}.png",optimize=True)
        merged.paste(strip,(left,0))
    assert merged.tobytes()==source.tobytes()
    print(f"Verified {count} reveal panels against the original bridge.")


def trim_old_abutments():
    assets=GAME/"assets"/"reference"
    rules=(("home","paths","ground-home",-320,167),("quarry","quarry-road","quarry-ground-base",-736,600))
    for key,road,ground,left,world_edge in rules:
        origin=PLACEMENT[key][0]+5.6*SX+left*SCALE
        edge=round((world_edge-origin)/SCALE)
        with Image.open(assets/f"{road}.png") as source, Image.open(assets/f"{ground}.png") as top:
            surface=source.convert("RGBA")
            mask=surface.getchannel("A")
            bounds=(0,0,edge,surface.height) if key=="home" else (edge,0,surface.width,surface.height)
            mask.paste(ImageChops.darker(mask.crop(bounds),top.convert("RGBA").getchannel("A").crop(bounds)),bounds)
            surface.putalpha(mask)
            surface.save(assets/f"{road}-bank.png",optimize=True)


if __name__=="__main__":
    draw_landings()
    slice_tide_bridge()
    trim_old_abutments()
