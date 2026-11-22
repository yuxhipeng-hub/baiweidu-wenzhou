"""Build eight-frame walking strips from the current standing portraits."""
import math
from pathlib import Path
from PIL import Image, ImageEnhance

ROOT = Path(__file__).resolve().parent / "game" / "assets" / "sprites"
H = 64
WIDTH = 54
FRAMES = 8
FACE = {
    ("fisher","front"):(44,14), ("fisher","back"):(46,15), ("fisher","side"):(44,None),
    ("alan","front"):(56,20), ("alan","back"):(56,20), ("alan","side"):(55,None),
}


def posed_leg(frame, leg, x, y, stride, lift, shadow):
    if shadow:
        alpha=leg.getchannel("A")
        leg=ImageEnhance.Brightness(leg).enhance(.72)
        leg.putalpha(alpha)
    for row in range(leg.height):
        amount = (row/max(1,leg.height-1))**1.35
        strip=leg.crop((0,row,leg.width,row+1))
        frame.alpha_composite(strip,(x+round(stride*amount),y+row-round(lift*amount)))


for (kind,view),(cut,split) in FACE.items():
    original=Image.open(ROOT / f"{kind}_{view}.png").convert("RGBA")
    original=original.crop(original.getbbox())
    image=original.resize((round(original.width*H/original.height),H),Image.Resampling.BOX)
    strip=Image.new("RGBA",(WIDTH*(FRAMES+1),H+3))
    x=(WIDTH-image.width)//2
    strip.alpha_composite(image,(x,0))
    if split:
        legs=[(image.crop((0,cut,split,H)),x),(image.crop((split,cut,image.width,H)),x+split)]
    else:
        leg=image.crop((0,cut,image.width,H))
        legs=[(leg,x-1),(leg,x)]
    for i in range(FRAMES):
        t=(i+.35)*math.tau/FRAMES
        stride=math.cos(t)
        rise=round(abs(math.sin(t)))
        frame=Image.new("RGBA",(WIDTH,H+3))
        upper=image.crop((0,0,image.width,cut+2))
        for j,(leg,left) in enumerate(legs):
            motion=stride*(1 if j==0 else -1)
            swing=math.sin(t)*(1 if j==0 else -1)
            if view=="side":
                posed_leg(frame,leg,left,cut-rise,motion*(7 if kind=="fisher" else 4),max(0,swing)*3,j==0)
            else:
                posed_leg(frame,leg,left,cut-rise,motion*.9,max(0,swing)*(4 if kind=="fisher" else 2),False)
        frame.alpha_composite(upper,(x,-rise))
        strip.alpha_composite(frame,((i+1)*WIDTH,0))
    strip.save(ROOT / f"{kind}_{view}_walk.png",optimize=True)
