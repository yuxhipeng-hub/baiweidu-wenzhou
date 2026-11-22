"""Paint the ferry's two moored views and Ahai on the native pixel grid."""

from 绘制整合地表 import Ink, rgb


def shapes(canvas, layers):
    for color, vertices in layers:
        canvas.shape([(x, canvas.h-y) for x, y in vertices], rgb(color))


def blocks(canvas, layers):
    for color, x, y, width, height in layers:
        canvas.rect(x, canvas.h-y-height, width, height, rgb(color))


OUTLINE = 0x282633
HULL_SHADOW = 0x473631
HULL = 0x644635
HULL_EDGE = 0x9B6A48
DECK = 0x926749
DECK_SEAM = 0x694B3B
COVER_SHADOW = 0x70583E
COVER = 0xA88656
COVER_EDGE = 0xC2A16B
ROPE = 0xB19A79
LAMP = 0xF3BD65


def side_ferry():
    canvas = Ink(46, 25)
    shapes(canvas, [
        (OUTLINE, [(1,12),(8,8),(35,8),(44,11),(46,15),(42,20),(35,23),(9,23),(3,19)]),
        (HULL_SHADOW, [(2,13),(9,9),(35,9),(43,12),(44,15),(40,20),(34,22),(10,22),(4,18)]),
        (HULL, [(3,14),(13,15),(38,13),(44,13),(41,18),(34,20),(11,20),(6,18)]),
        (DECK, [(3,12),(9,9),(34,9),(42,12),(39,15),(9,16)]),
        (HULL_EDGE, [(2,13),(9,15),(36,15),(43,12),(43,14),(36,17),(10,17),(4,15)]),
        (OUTLINE, [(5,8),(9,4),(20,4),(25,7),(25,13),(23,15),(22,11),(8,11),(7,15),(5,14)]),
        (COVER_SHADOW, [(6,8),(10,5),(20,5),(24,8),(23,11),(6,11)]),
        (COVER, [(7,8),(10,5),(19,5),(23,7),(23,9),(7,9)]),
    ])
    blocks(canvas, [
        (COVER_EDGE,11,5,8,1),(COVER_EDGE,8,7,3,1),(COVER_EDGE,16,7,4,1),
        (COVER_SHADOW,13,6,1,2),(COVER_SHADOW,19,6,1,2),
        (HULL_EDGE,6,10,1,4),(HULL_EDGE,23,10,1,4),
        (DECK_SEAM,25,10,1,4),(DECK_SEAM,34,9,1,5),(DECK_SEAM,38,10,1,3),
        (HULL_EDGE,29,12,4,1),(HULL_EDGE,36,11,2,1),
        (HULL_EDGE,12,18,10,1),(HULL_EDGE,29,17,5,1),
        (ROPE,32,14,3,1),(ROPE,31,15,4,1),
        (OUTLINE,40,6,2,6),(HULL,40,6,1,5),(OUTLINE,41,8,3,4),(LAMP,42,9,1,2),
    ])
    return canvas


def upright_ferry():
    canvas = Ink(22, 39)
    shapes(canvas, [
        (OUTLINE, [(9,1),(13,1),(19,8),(21,15),(21,29),(19,35),(15,38),(7,38),(3,35),(1,29),(1,15),(3,8)]),
        (HULL_SHADOW, [(10,3),(12,3),(18,9),(20,15),(20,29),(18,34),(14,37),(8,37),(4,34),(2,29),(2,15),(4,9)]),
        (HULL_EDGE, [(10,3),(12,3),(18,9),(20,16),(20,27),(17,34),(5,34),(2,28),(2,16),(4,9)]),
        (DECK, [(10,5),(12,5),(17,10),(19,16),(19,27),(16,32),(6,32),(3,27),(3,16),(5,10)]),
        (HULL, [(3,30),(8,33),(14,33),(19,30),(17,34),(14,36),(8,36),(5,34)]),
        (OUTLINE, [(5,9),(9,6),(13,6),(17,9),(17,18),(16,20),(15,19),(15,16),(7,16),(7,19),(5,19)]),
        (COVER_SHADOW, [(6,9),(9,7),(13,7),(16,9),(16,16),(6,16)]),
        (COVER, [(7,9),(9,7),(13,7),(15,9),(15,15),(7,15)]),
    ])
    blocks(canvas, [
        (COVER_EDGE,9,8,4,1),(COVER_EDGE,8,10,1,5),(COVER_EDGE,12,9,2,1),
        (COVER_SHADOW,7,12,8,1),(HULL_EDGE,6,16,1,3),(HULL_EDGE,15,16,1,3),
        (DECK_SEAM,4,21,14,1),(DECK_SEAM,4,25,14,1),(DECK_SEAM,5,29,12,1),
        (HULL_EDGE,6,22,5,1),(HULL_EDGE,9,27,4,1),(HULL_EDGE,8,34,6,1),
        (ROPE,6,22,2,2),(ROPE,14,23,3,1),(ROPE,14,24,2,1),
        (OUTLINE,10,29,3,5),(HULL,10,30,1,4),(LAMP,11,30,1,2),
    ])
    return canvas


def ahai():
    canvas = Ink(24, 44)
    hair_shadow, hair, hair_light = 0x242934, 0x383740, 0x54515A
    skin_shadow, skin, skin_light = 0xAA684F, 0xD99169, 0xEDB285
    teal_shadow, teal, teal_light = 0x284149, 0x3C6266, 0x58817D
    shapes(canvas, [
        (OUTLINE, [(4,19),(9,16),(16,16),(21,20),(23,28),(20,32),(18,32),(19,41),(18,44),
                   (12,44),(11,41),(10,44),(3,44),(3,41),(6,37),(5,31),(2,31),(1,27)]),
        (0x393D48, [(6,29),(18,28),(17,35),(18,41),(13,42),(11,35),(9,41),(5,41),(6,36)]),
        (0x51535A, [(7,31),(11,31),(9,37),(8,40),(6,40)]),
        (0x51535A, [(13,31),(17,31),(16,36),(17,40),(14,40)]),
        (teal_shadow, [(5,20),(9,17),(16,17),(20,21),(22,27),(18,29),(17,28),(6,29),(3,28),(3,24)]),
        (teal, [(5,21),(9,18),(15,18),(19,20),(20,25),(17,26),(16,24),(17,28),(7,29),(6,24),(5,26),(3,26)]),
        (teal_light, [(5,21),(8,19),(10,20),(9,23),(7,25),(6,24),(5,25),(4,25)]),
        (skin_shadow, [(4,26),(7,27),(7,30),(4,30),(3,29)]),
        (skin_shadow, [(18,26),(21,26),(21,29),(19,31),(17,29)]),
        (hair_shadow, [(4,5),(8,2),(13,1),(19,3),(21,7),(20,13),(16,16),(15,18),
                       (8,18),(5,15),(3,12),(3,8)]),
        (skin_shadow, [(5,8),(10,5),(17,6),(19,10),(17,15),(14,17),(9,17),(5,14)]),
        (skin, [(5,9),(9,7),(15,6),(17,8),(17,13),(14,16),(9,16),(5,13)]),
        (skin_light, [(6,9),(10,8),(14,8),(15,11),(14,14),(10,15),(7,13),(6,12)]),
        (hair, [(4,6),(8,3),(13,2),(18,4),(20,7),(19,11),(17,11),(16,7),
                (13,8),(12,6),(9,9),(8,8),(5,10)]),
        (hair_light, [(6,6),(9,4),(13,3),(16,4),(11,5),(8,7)]),
        (teal_shadow, [(14,18),(16,18),(12,23),(10,27),(9,26),(11,22)]),
    ])
    blocks(canvas, [
        (OUTLINE,7,10,1,2),(OUTLINE,12,10,1,2),(skin_shadow,8,13,1,1),
        (0x9A634D,9,14,3,1),(skin,4,27,1,2),(skin,19,27,1,2),
        (0x8B684D,6,28,12,2),(0xC29B65,7,28,8,1),(0xC29B65,14,29,2,4),
        (0x685044,4,41,5,2),(0x685044,13,41,5,2),
        (0xB39065,5,41,4,1),(0xB39065,14,41,3,1),
    ])
    return canvas


def ahai_wave_sheet():
    width, height = 28, 44
    sheet = Ink(width*3, height)
    idle = ahai()
    for frame in range(3):
        pose = Ink(width, height)
        for row in range(height):
            source = row*idle.w*4
            dest = row*width*4
            pose.pixels[dest:dest+idle.w*4] = idle.pixels[source:source+idle.w*4]
        if frame:
            pose.rect(18, height-32, width-18, 13, (0,0,0,0))
            hand = (23,16) if frame==1 else (25,15)
            hx,hy = hand
            shapes(pose, [
                (OUTLINE, [(16,19),(19,19),(21,21),(hx-2,hy+1),(hx-2,hy-2),
                           (hx+2,hy-2),(hx+3,hy+1),(hx+1,hy+4),(22,26),(19,28),(17,25)]),
                (0x3C6266, [(17,20),(19,20),(21,23),(hx-1,hy+3),(hx+1,hy+4),(21,25),(19,26),(17,24)]),
                (0x58817D, [(17,20),(19,20),(20,22),(19,24),(17,22)]),
            ])
            blocks(pose, [(0xAA684F,hx-1,hy-1,3,4),(0xEDB285,hx,hy-1,2,2)])
        for row in range(height):
            start=row*width*4
            dest=(row*sheet.w+frame*width)*4
            sheet.pixels[dest:dest+width*4] = pose.pixels[start:start+width*4]
    return sheet


if __name__ == "__main__":
    side_ferry().png("island-ferry-side")
    upright_ferry().png("island-ferry-upright")
    ahai().png("ahai-pixel")
    ahai_wave_sheet().png("ahai-wave")
