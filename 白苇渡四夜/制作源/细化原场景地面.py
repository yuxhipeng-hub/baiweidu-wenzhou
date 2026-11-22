"""Add sparse material accents to the original terrain without moving its pixels."""

from pathlib import Path
import random

from PIL import Image


ROOT=Path(__file__).resolve().parent
SOURCE=ROOT/"原地表"
OUTPUT=ROOT.parent/"game"/"assets"/"reference"


def polish(source):
    randomizer=random.Random(source.stem)
    paving=source.stem in ("paths","quarry-road")
    with Image.open(source) as original:
        image=original.convert("RGBA")
    pixels=image.load()
    subtle=[]
    for y in range(1,image.height-1):
        for x in range(1,image.width-1):
            r,g,b,a=pixels[x,y]
            if a<250:
                continue
            coast=any(pixels[x+dx,y+dy][3]<180 for dx,dy in ((-1,0),(1,0),(0,-1),(0,1)))
            pick=randomizer.random()
            if coast and pick<.34:
                shift=(3,4,2)
            elif paving and r>92 and pick<.056:
                shift=(9,8,9) if pixels[x,y-1][0]<r-7 else (-5,-4,-4)
            elif pick<.035 and max(r,g,b)<116:
                shift=(5,6,3) if g>=r-3 else (8,6,4)
            elif pick>.982:
                shift=(-4,-4,-2)
            else:
                continue
            subtle.append((x,y,tuple(min(255,max(0,c+d)) for c,d in zip((r,g,b),shift))+(a,)))
    for x,y,color in subtle:
        pixels[x,y]=color
    image.save(OUTPUT/source.name,optimize=True)


if __name__=="__main__":
    for file in sorted(SOURCE.glob("*.png")):
        polish(file)
