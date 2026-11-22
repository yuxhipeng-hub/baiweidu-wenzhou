"""Crop existing transparent art for the Dora runtime."""
from pathlib import Path
from PIL import Image
import sys

ASSETS=Path(__file__).resolve().parent/"game"/"assets"

def import_asset(path,name):
    with Image.open(path) as im:
        sprite=im.convert("RGBA")
        alpha=sprite.getchannel("A")
        assert alpha.getextrema()[0]==0 and alpha.getextrema()[1]>=247,name
        sprite=sprite.crop(alpha.point(lambda v:255 if v>=75 else 0).getbbox())
        sprite.thumbnail((530,420),Image.Resampling.LANCZOS)
        sprite.save(ASSETS/(name+".png"),optimize=True)

if __name__=="__main__":
    for pair in sys.argv[1:]:
        name,path=pair.split("=",1)
        import_asset(path,name)

