"""Reduce Blender RGBA orthographic previews to the runtime pixel-art grid."""
import sys
from pathlib import Path
from PIL import Image, ImageFilter

source = Path(sys.argv[1])
target = Path(__file__).resolve().parent / "game" / "assets" / "equipment"
target.mkdir(exist_ok=True)
for key in ("old","hammer","bow","arrow","torch"):
    image = Image.open(source / f"{key}.png").convert("RGBA")
    image = image.resize((48,48),Image.Resampling.BOX)
    alpha = image.getchannel("A").point(lambda a: 255 if a >= 112 else 0)
    colors = image.convert("RGB").quantize(colors=36,dither=Image.Dither.NONE).convert("RGBA")
    colors.putalpha(alpha)
    result = Image.new("RGBA",image.size,"#272632")
    result.putalpha(alpha.filter(ImageFilter.MaxFilter(3)))
    result.alpha_composite(colors)
    result.save(target / f"{key}.png",optimize=True)
