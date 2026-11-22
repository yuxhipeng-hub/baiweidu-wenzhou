"""Build reusable ground-only masks from our Lua authored geometry and material textures."""
from pathlib import Path
import random
import re
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent / "game"
ASSETS = ROOT / "assets"
PIXEL = ASSETS / "pixel"
SIZE = (1160, 540)
TILE = 32

PALETTES = {
    "grass": ("#353e37", "#46513b", "#505b41", "#626b47", "#81825c"),
    "mud": ("#36353a", "#4b4542", "#565046", "#666054", "#837162"),
    "stone": ("#30313e", "#585464", "#656070", "#746978", "#918389"),
    "wood": ("#3c2930", "#624336", "#77513d", "#895d43", "#ab7650"),
    "salt": ("#4a495c", "#5c6175", "#798697", "#9fa9b0", "#c5c4b5"),
    "shoal": ("#263f47", "#34565b", "#405f5d", "#60736b", "#859384"),
    "quarry": ("#343842", "#4c4c55", "#58555b", "#6a646a", "#8b837d"),
    "sand": ("#3d4146", "#5b5149", "#6d5e50", "#806d59", "#9f876c"),
    "basalt": ("#272e39", "#3b424e", "#454a55", "#595b64", "#756b70"),
}

def pixel_tile(material, variant):
    ink, dark, mid, light, accent = PALETTES[material]
    tile = Image.new("RGB", (TILE, TILE), dark)
    d = ImageDraw.Draw(tile)
    rng = random.Random(859 * variant + 17)
    if material == "stone":
        # Offset courses, chipped joints, loose stones and occasional moss.
        offset_variants=(0,-2,1,-1,2,-3,1,0)
        shift=offset_variants[variant]
        for y, offset in ((-10, -6), (0, -2), (10, -10), (21, -5)):
            for base_x in range(offset-13, TILE+1, 13):
                x=base_x+shift
                d.polygon([(x,y+2),(x+2,y),(x+10,y),(x+12,y+2),
                           (x+12,y+7),(x+10,y+9),(x+1,y+8),(x,y+6)], fill=ink)
                d.polygon([(x+1,y+2),(x+3,y+1),(x+10,y+1),(x+11,y+3),
                           (x+11,y+7),(x+9,y+8),(x+2,y+7),(x+1,y+6)],
                          fill=rng.choice((dark,mid,mid,light)))
                d.line((x+3,y+1,x+9,y+1), fill=accent)
                d.line((x+2,y+6,x+8,y+7), fill=dark)
                if rng.randrange(3)==0:
                    d.line([(x+5,y+5),(x+7,y+4),(x+8,y+2)], fill=ink)
                if rng.randrange(7)==0:
                    d.line([(x+2,y+8),(x+5,y+8),(x+7,y+7)],fill="#5c654e")
                    d.point((x+4,y+7),fill="#777959")
    elif material == "wood":
        for y in range(0,TILE,8):
            d.rectangle((0,y,31,y+6), fill=rng.choice((dark,mid,light)))
            d.line((0,y+7,31,y+7), fill=ink)
            d.line((0,y,31,y), fill=accent)
            seam = rng.randrange(4,28)
            d.line((seam,y,seam,y+6), fill=ink)
            for x in (seam-2,seam+2):
                d.point((x,y+4), fill=ink)
            for _ in range(5):
                x = rng.randrange(31)
                yy = y+rng.randrange(2,7)
                d.line((x,yy,x+rng.randrange(2,10),yy), fill=rng.choice((dark,mid,light)))
    else:
        for _ in range(41):
            x,y = rng.randrange(TILE),rng.randrange(TILE)
            length = rng.choice((1,2,3,5))
            d.line((x,y,x+length,y), fill=rng.choice((ink,dark,mid,mid,light)))
        for _ in range(4):
            x,y = rng.randrange(2,28),rng.randrange(3,30)
            if material == "grass":
                d.line([(x-2,y-2),(x,y),(x+1,y-4)], fill=light)
                d.point((x+1,y-4), fill=accent)
                if rng.randrange(4)==0:
                    d.line((x-2,y+1,x+1,y+1),fill=ink)
                    d.point((x-1,y),fill="#898176")
            elif material == "salt":
                d.polygon([(x-2,y),(x,y-3),(x+3,y),(x+1,y+1)], fill=light)
                d.point((x,y-2),fill=accent)
            elif material == "shoal":
                d.arc((x-4,y-3,x+4,y+2), 15,160, fill=light)
                d.line((x,y+1,x+4,y+1), fill=ink)
            else:
                d.line((x-2,y,x+1,y), fill=ink)
                d.line((x-1,y-1,x+1,y-1), fill=accent)
    return tile

def build_pixel_assets():
    PIXEL.mkdir(exist_ok=True)
    art = {
        "house":156,"tower":75,"tree":90,"reed":30,"temple":177,"gate_arch":146,
        "cliff":63,"wood_crate":28,"carried_lamp":13,"wreck":93,
        "boss_tide_sha":80,"boss_storm_bell":80,"boss_mist_lantern":80,
        "shigandang":39,"pillar":37,
    }
    for name, width in art.items():
        source=ASSETS/f"{name}.png"
        if not source.exists():
            continue
        sprite=Image.open(source).convert("RGBA")
        size=(width,round(sprite.height*width/sprite.width))
        sprite=sprite.resize(size,Image.Resampling.BOX)
        alpha=sprite.getchannel("A").point(lambda value: 255 if value>=104 else 0)
        colors=sprite.convert("RGB").quantize(colors=34,dither=Image.Dither.NONE).convert("RGBA")
        colors.putalpha(alpha)
        edge=Image.new("RGBA",size,"#252532")
        edge.putalpha(alpha.filter(ImageFilter.MaxFilter(3)))
        edge.alpha_composite(colors)
        edge.save(PIXEL/f"{name}.png",optimize=True)

    for name, width, height in (("shigandang",39,37),("pillar",37,51)):
        stone=Image.new("RGBA",(width,height))
        d=ImageDraw.Draw(stone)
        mid=width//2
        d.polygon([(1,height-4),(5,height-10),(mid-11,height-12),
                   (mid-12,6),(mid-6,1),(mid+8,2),(mid+12,7),
                   (mid+12,height-14),(width-5,height-10),(width-2,height-4),(width-5,height-1),(4,height-1)],fill="#292836")
        d.polygon([(5,height-5),(8,height-10),(mid+10,height-12),(width-5,height-5),
                   (width-7,height-3),(7,height-3)],fill="#57505f")
        d.polygon([(mid-10,height-9),(mid-10,7),(mid-5,3),(mid+6,4),
                   (mid+9,8),(mid+8,height-10)],fill="#767082")
        d.polygon([(mid+5,5),(mid+9,8),(mid+8,height-10),(mid+2,height-10)],fill="#534c5e")
        d.line([(mid-8,height-12),(mid-8,8),(mid-4,5),(mid+3,6)],fill="#a19498")
        d.line([(mid-8,height-14),(mid-3,height-16),(mid+5,height-15)],fill="#655f71")
        for y in range(11,height-9,5):
            if name=="shigandang":
                d.line((mid-3,y,mid+3,y),fill="#474353")
                d.point((mid,y+1),fill="#b19b93")
            else:
                d.line((mid-7,y,mid-5,y-2),fill="#60586b")
        d.line((6,height-6,13,height-6),fill="#6f7759")
        d.point((10,height-7),fill="#909477")
        stone.save(PIXEL/f"{name}.png",optimize=True)

    halo=Image.new("RGBA",(53,53))
    d=ImageDraw.Draw(halo)
    for radius,color in ((24,(219,110,43,12)),(20,(232,130,54,20)),
                         (15,(249,162,64,33)),(10,(255,185,87,48)),(5,(255,216,139,74))):
        d.ellipse((26-radius,26-radius,26+radius,26+radius),fill=color)
    halo.save(PIXEL/"light_pool.png",optimize=True)

    rng=random.Random(419)
    sea=Image.new("RGB",(106,106),"#102637")
    d=ImageDraw.Draw(sea)
    for y in range(106):
        colors=("#102637","#112b43","#142d48","#15334c","#132c42")
        d.line((0,y,105,y),fill=colors[(y//7+y//29)%len(colors)])
    for _ in range(338):
        x,y=rng.randrange(106),rng.randrange(106)
        span=rng.randrange(2,13)
        color=rng.choice(("#122638","#163650","#1b4058","#23465e","#2b5266"))
        for xx in range(x,x+span):
            d.point((xx%106,y),fill=color)
        if span>8:
            d.line((x+1,y+1,x+3,y+1),fill="#1c3b56")
    sea.save(PIXEL/"sea.png",optimize=True)

def table(src, key):
    start = re.search(r"\b"+re.escape(key)+r"\s*=\s*\{",src).end()-1
    n=0
    for i in range(start,len(src)):
        if src[i]=="{": n+=1
        elif src[i]=="}":
            n-=1
            if n==0: return src[start+1:i]
    raise ValueError(key)

def rows(src):
    return [tuple(map(int,re.findall(r"-?\d+", row))) for row in re.findall(r"\{([^{}]+)\}",src)]

def screen(x,y,z=0):
    return round(x), SIZE[1]-1-round(y*.81+z)

def quad(b):
    x,y,w,h=b[:4]
    return [(x,y),(x+w,y),(x+w,y+h),(x,y+h)]

def field(material):
    variants = [pixel_tile(material, v) for v in range(8)]
    out=Image.new("RGB",SIZE)
    rng=random.Random(3137)
    for y in range(0,SIZE[1],TILE):
        for x in range(0,SIZE[0],TILE):
            out.paste(rng.choice(variants),(x,y))
    return out

def mask(polys,z):
    a=Image.new("L",SIZE)
    d=ImageDraw.Draw(a)
    for poly in polys:
        d.polygon([screen(x,y,z(y)) for x,y in poly],fill=255)
    return a

def texture(image, material, polys, z, edge=False):
    footprint=mask(polys,z)
    if edge:
        widened=footprint.filter(ImageFilter.MaxFilter(5))
        image.paste(PALETTES[material][0],(0,0,SIZE[0],SIZE[1]),widened)
    image.paste(field(material),(0,0),footprint)
    if edge:
        rng=random.Random(719)
        detail=ImageDraw.Draw(image)
        for poly in polys:
            for a,b in zip(poly,poly[1:]+poly[:1]):
                ax,ay=screen(*a,z(a[1]))
                bx,by=screen(*b,z(b[1]))
                length=max(abs(bx-ax),abs(by-ay))
                for i in range(3,length,5):
                    if rng.randrange(4)==0:
                        continue
                    x=round(ax+(bx-ax)*i/length)+rng.randrange(-1,2)
                    y=round(ay+(by-ay)*i/length)+rng.randrange(-2,3)
                    detail.rectangle((x,y,x+1+rng.randrange(2),y+1),fill=PALETTES[material][3])
                    detail.point((x,y),fill=PALETTES[material][4])

def save(image, outline,z,name):
    border=mask(outline,z)
    lip=Image.new("RGBA",SIZE,PALETTES["stone"][0])
    inside=border.filter(ImageFilter.MinFilter(3))
    lip.paste(image,(0,0),inside)
    lip.putalpha(border)
    lip.save(ASSETS/f"ground_{name}.png",optimize=True)

def island():
    source=(ROOT/"room.lua").read_text(encoding="utf8")
    banks=[rows(table(source,n)) for n in ("bank","farBank")]
    paths=[quad(b) for b in rows(table(source,"stoneRoads"))]
    deck=quad(tuple(map(int,re.findall(r"\d+",table(source,"boardwalk")))))
    z=lambda y:0
    image=Image.new("RGB",SIZE)
    texture(image,"grass",banks,z)
    texture(image,"mud",[quad((155,133,289,130))],z,True)
    texture(image,"shoal",[quad((511,147,141,63))],z,True)
    texture(image,"stone",paths,z,True)
    texture(image,"wood",[deck],z,True)
    save(image,banks,z,"village_home")

def rooms():
    coast=(ROOT/"config"/"coasts.lua").read_text(encoding="utf8")
    source=(ROOT/"atlas.lua").read_text(encoding="utf8")
    paths={
     "quarry":([(68,200),(142,148),(260,137),(461,172),(520,271),(685,294),(675,354),(470,319),(390,363),(352,443),(310,404),
               (351,346),(433,303),(464,207),(250,179),(143,194),(83,233)],),
     "village":(rows(table(coast,"C.villageDeck")),),
     "gate":([(180,160),(376,82),(589,153),(640,337),(548,405),(204,408),(150,342)],),
     "salt":([(78,164),(191,139),(331,145),(337,208),(347,274),(512,286),(710,308),(707,351),(590,351),(314,319),(299,220),(173,210),(78,212)],),
     "reeds":([(76,177),(235,153),(328,206),(339,286),(412,332),(584,331),(699,310),(706,359),(541,365),(393,369),(299,319),(286,239),(229,199),(87,215)],),
     "wreck":([(68,155),(248,135),(515,124),(661,192),(701,310),(674,383),(405,418),(221,380),(111,306),(56,228)],),
     "granny":([(343,78),(400,76),(406,148),(452,203),(460,288),(400,337),(298,305),(298,263),(389,271),(410,224),(356,168)],),
     "cliff":([(347,74),(400,82),(428,149),(562,195),(579,248),(491,298),(348,313),(339,372),(401,424),(382,454),(312,424),(285,371),(301,276),
                (460,248),(504,215),(411,190),(367,160)],),
     "temple":([(177,154),(360,83),(540,118),(619,162),(650,345),(533,408),(216,401),(145,322)],),
     "tower":([(380,85),(540,117),(628,214),(604,320),(499,398),(276,387),(161,304),(143,209),(236,115)],),
     "seawall":([(73,169),(262,142),(602,147),(712,202),(696,293),(591,316),(249,301),(68,221)],),
    }
    bases={"quarry":"quarry","gate":"basalt","village":"shoal","salt":"shoal","reeds":"shoal",
           "wreck":"sand","cliff":"basalt","temple":"quarry","tower":"basalt","seawall":"sand"}
    for name,polys in paths.items():
        outline=[rows(table(coast,"C."+name))]
        rise=int(re.search(r"\brise=(\d+)",table(source,"A."+name)).group(1))
        def z(y): return rise*max(0,min(1,(y-218)/72))
        image=Image.new("RGB",SIZE)
        texture(image,bases.get(name,"grass"),outline,z)
        material="wood" if name in {"tower","reeds","village"} else "stone"
        if name=="granny": material="mud"
        texture(image,material,polys,z,True)
        if name=="salt":
            pads=[quad((x,y,72,44)) for x in (409,496,583) for y in (126,181)]
            texture(image,"salt",pads,z,True)
        save(image,outline,z,name)

if __name__=="__main__":
    build_pixel_assets()
    island()
    rooms()

