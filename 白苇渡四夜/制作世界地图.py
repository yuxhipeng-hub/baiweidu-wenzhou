"""Compose a pixel atlas from the Dora scene terrain and landmark sprites."""
from pathlib import Path
import random
import re
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageOps


ROOT = Path(__file__).resolve().parent / "game"
sys.path.insert(0,str(ROOT.parent/"制作源"))
from 原场景坐标 import PLACEMENT as REFERENCE, SCALE as PIXEL_SCALE, SX, SY, SZ, landings

ASSETS = ROOT / "assets"
CONFIG = (ROOT / "config/world_map.lua").read_text(encoding="utf-8")
SIZE = tuple(map(int, re.search(r"size=\{(\d+),(\d+)\}", CONFIG).groups()))
SCALE = float(re.search(r"scale=(\.\d+)", CONFIG).group(1))
ORIGIN = tuple(map(int, re.search(r"origin=\{(\d+),(\d+)\}", CONFIG).groups()))
AREAS = (ROOT / "config/land_world.lua").read_text(encoding="utf-8").split("-- Each end", 1)[0]
PLACEMENT = {k: tuple(map(int, (x, y, z))) for k, x, y, z in
             re.findall(r'(\w+)=\{(-?\d+),(-?\d+),(-?\d+),"[^"]+"\}', AREAS)}
SPRITES = {
    "reed": "reeds-2", "cliff": "headland", "gate_arch": "sluice",
    "wreck": "wreck-hull",
}

# Low and high shades tint the scene's texture while preserving its material detail.
TINTS = {
    "home": ((62, 63, 51), (154, 155, 94)),
    "granny": ((52, 69, 62), (124, 146, 98)),
    "quarry": ((63, 61, 73), (163, 142, 140)),
    "gate": ((52, 63, 70), (124, 146, 132)),
    "village": ((44, 65, 70), (123, 147, 123)),
    "salt": ((79, 68, 70), (194, 157, 133)),
    "reeds": ((41, 66, 62), (136, 145, 91)),
    "wreck": ((67, 58, 65), (155, 120, 95)),
    "cliff": ((53, 62, 79), (146, 148, 167)),
    "temple": ((62, 62, 70), (141, 142, 125)),
    "tower": ((58, 61, 80), (137, 127, 132)),
    "seawall": ((54, 64, 79), (150, 163, 168)),
}

# Foot points are in the same projected units as the terrain texture.
LANDMARKS = {
    "home": [("house",263,205,30), ("tower",827,198,12), ("reed",216,108,6), ("reed",426,126,6)],
    "granny": [("house",375,269,25), ("reed",290,222,6)],
    "quarry": [("quarry-mine",157,239,25), ("quarry-forge",178,336,23),
               ("quarry-pine",316,387,12), ("quarry-pine",484,398,11)],
    "gate": [("gate_arch",377,331,34), ("shigandang",246,206,7), ("shigandang",517,206,7)],
    "village": [("house",279,243,16), ("house",591,246,22), ("house",460,323,19)],
    "salt": [("house",222,258,18), ("reed",490,135,7), ("reed",636,215,6)],
    "reeds": [("reed",175,203,16), ("reed",320,231,14), ("reed",485,180,12), ("reed",609,235,14)],
    "wreck": [("wreck",374,197,42), ("cliff",565,284,13)],
    "cliff": [("cliff",265,164,21), ("cliff",528,242,23), ("cliff",326,310,25)],
    "temple": [("temple",380,355,38), ("pillar",242,159,8), ("pillar",521,159,8)],
    "tower": [("tower",373,286,23)],
    "seawall": [("cliff",204,231,15), ("cliff",421,233,17), ("cliff",605,233,14)],
}


def reference_texture(key):
    texture=Image.new("RGBA",(580,280))
    for area,name,_,_ in landings():
        if area==key:
            with Image.open(ASSETS/"integrated"/f"ground-{name}.png") as source:
                texture.alpha_composite(source.convert("RGBA"))
    bx,by,base=REFERENCE[key]
    left=-320 if key=="home" else -736
    u=round((bx+5.6*SX+left*PIXEL_SCALE)/2)
    v=round((.81*(by+3.2*SY)-base*SZ-180*PIXEL_SCALE)/2)
    names=("ground-home","ground-north","ground-beacon","paths-bank","stairs","east-deck") if key=="home" else (
        "quarry-ground-base","quarry-cliff-shelf","quarry-ground-shelf","quarry-cliff-lookout",
        "quarry-ground-lookout","quarry-road-bank","quarry-stairs")
    for name in names:
        with Image.open(ASSETS/"reference"/(name+".png")) as source:
            layer=source.convert("RGBA").resize(tuple(round(n*PIXEL_SCALE/2) for n in source.size),
                                                Image.Resampling.NEAREST)
        texture.alpha_composite(layer,(u,texture.height-v-layer.height))
    return texture


def terrain(key, x, y):
    if key in REFERENCE:
        texture=reference_texture(key)
    else:
        with Image.open(ASSETS/"integrated"/f"ground-{key}.png") as source:
            texture=source.convert("RGBA")
    unit = 1160 / texture.width
    factor = 1 / (SCALE * unit)
    transform = (factor, 0, -x * factor, 0, factor, texture.height - y * factor)
    sample = texture.transform(SIZE, Image.Transform.AFFINE, transform, Image.Resampling.BILINEAR)
    mask = sample.getchannel("A").point(lambda alpha: 255 if alpha >= 128 else 0)
    gray = ImageOps.grayscale(sample).point(lambda value: max(0, min(255, (value - 24) * 3)))
    tone = ImageOps.colorize(gray, *TINTS[key], mid=None)
    # Retain some of the scene colors so stone roads and wood remain distinguishable.
    layer = Image.blend(tone, sample.convert("RGB"), .32)
    return layer, mask


def sea():
    rng = random.Random(1043)
    image = Image.new("RGB", SIZE, "#101e30")
    draw = ImageDraw.Draw(image)
    for y in range(6, SIZE[1] - 6):
        blue = int(12 * min(y, SIZE[1] - y, 45) / 45)
        draw.line((4,y,SIZE[0]-5,y), (16, 30 + blue // 2, 48 + blue))
    for _ in range(2250):
        y = rng.randrange(10, SIZE[1] - 9)
        x = rng.randrange(8, SIZE[0] - 15)
        span = rng.choice((1, 2, 3, 4, 7, 10))
        color = rng.choice(("#1c3448", "#1a3143", "#203b50", "#15283b", "#162b3d"))
        draw.line((x,y,x+span,y), fill=color)
        if span > 6 and rng.random() < .27:
            draw.line((x+2,y+1,x+span-2,y+1), fill="#264052")
    return image


def stamp_landmark(image, name, x, y, width):
    with Image.open(ASSETS / "integrated" / f"{SPRITES.get(name, name)}.png") as source:
        sprite = source.convert("RGBA")
    height = max(1, round(sprite.height * width / sprite.width))
    sprite = sprite.resize((width, height), Image.Resampling.BOX)
    mask = sprite.getchannel("A").point(lambda alpha: 255 if alpha > 106 else 0)
    px, py = round(x - width / 2), round(y - height + 1)
    draw = ImageDraw.Draw(image)
    draw.rectangle((px+2,round(y)-2,px+width,round(y)+2), fill="#292d34")
    image.paste(sprite, (px, py), mask)


def build():
    assert PLACEMENT.keys() == TINTS.keys()
    regions = [(key, ORIGIN[0] + wx * SCALE, ORIGIN[1] - (.81 * wy + z) * SCALE)
               for key, (wx, wy, z) in PLACEMENT.items()]
    image = sea()
    layers = []
    for key, x, y in regions:
        texture, mask = terrain(key, x, y)
        layers.append((key, texture, mask))
    for key, _, mask in layers:
        image.paste("#203849", (0,0), mask.filter(ImageFilter.MaxFilter(17)))
        image.paste("#2b4a55", (0,0), mask.filter(ImageFilter.MaxFilter(9)))
        image.paste("#597471", (0,0), mask.filter(ImageFilter.MaxFilter(3)))
        image.paste("#262f3b", (0,3), mask.crop((0,0,SIZE[0],SIZE[1]-3)))
    for key, layer, mask in layers:
        image.paste(layer, (0,0), mask)
    for key, x, y in regions:
        for name, px, py, width in LANDMARKS[key]:
            stamp_landmark(image,name,x+px*SCALE,y-py*SCALE,width)
    image.save(ASSETS / "world_atlas.png", optimize=True)

    with Image.open(ASSETS / "sprites/fisher_front.png") as source:
        portrait = source.convert("RGBA").crop((32,0,193,170))
    portrait = portrait.resize((14,15), Image.Resampling.BOX)
    portrait.putalpha(portrait.getchannel("A").point(lambda alpha: 255 if alpha > 96 else 0))
    portrait.save(ASSETS / "map_fisher.png", optimize=True)


if __name__ == "__main__":
    build()
