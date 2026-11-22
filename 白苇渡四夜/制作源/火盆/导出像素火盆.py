"""Trim and resample the transparent concept and flame passes for the game grid."""
from pathlib import Path

from PIL import Image, ImageChops


ROOT=Path(__file__).resolve().parent
DESTINATION=ROOT.parent.parent/"game/assets/integrated/brazier"


def projected(image,bounds,width):
    image=image.crop(bounds)
    height=round(image.height*width/image.width)
    return image.resize((width,height),Image.Resampling.NEAREST)


def export():
    DESTINATION.mkdir(exist_ok=True,parents=True)
    with Image.open(ROOT/"火盆概念.png") as source:
        body=source.convert("RGBA")
    visible=body.getchannel("A")
    assert visible.getextrema()[0]==0
    projected(body,visible.getbbox(),38).save(DESTINATION/"body.png",optimize=True)
    images=[]
    union=None
    for frame in range(1,5):
        with Image.open(ROOT/f"火焰原图-{frame}.png") as source:
            flame=source.convert("RGBA")
        images.append(flame)
        alpha=flame.getchannel("A")
        union=alpha if union is None else ImageChops.lighter(union,alpha)
    bounds=union.point(lambda a: 255 if a>75 else 0).getbbox()
    assert bounds
    for frame,image in enumerate(images,1):
        sprite=projected(image,bounds,19)
        alpha=sprite.getchannel("A")
        sprite.putalpha(alpha.point(lambda a: a if a>=72 else 0))
        assert sprite.getchannel("A").getbbox()
        sprite.save(DESTINATION/f"flame-{frame}.png",optimize=True)


if __name__=="__main__":
    export()
