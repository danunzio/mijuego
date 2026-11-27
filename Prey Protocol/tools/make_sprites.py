"""Genera los sprites base de Prey Protocol.

Uso (desde la carpeta del proyecto):
    python tools/make_sprites.py

Salida: assets/sprites/player.png, enemy.png y enemy_ranged.png (128x128 RGBA).
Se dibujan a 4x y se reducen con LANCZOS para bordes suaves.
"""

import math
import os

from PIL import Image, ImageChops, ImageDraw

SIZE = 128
SUPERSAMPLE = 4
CANVAS = SIZE * SUPERSAMPLE
OUT_DIR = os.path.join("assets", "sprites")

PLAYER_OUTLINE = (16, 34, 44, 255)
PLAYER_BODY = (98, 216, 255, 255)
PLAYER_DARK = (53, 185, 232, 255)
PLAYER_LIGHT = (190, 244, 255, 255)

ENEMY_OUTLINE = (42, 13, 18, 255)
ENEMY_BODY = (240, 84, 84, 255)
ENEMY_DARK = (184, 54, 54, 255)
RANGED_BODY = (166, 108, 255, 255)
RANGED_DARK = (122, 63, 208, 255)


def canvas() -> Image.Image:
    return Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))


def scaled(values):
    return [value * SUPERSAMPLE for value in values]


def ellipse(draw: ImageDraw.ImageDraw, box, fill=None, outline=None, width=0):
    draw.ellipse(scaled(box), fill=fill, outline=outline, width=int(width * SUPERSAMPLE))


def polygon(draw: ImageDraw.ImageDraw, points, fill=None, outline=None, width=0):
    draw.polygon(scaled([coord for point in points for coord in point]), fill=fill)
    if outline and width:
        closed = points + [points[0]]
        draw.line(
            scaled([coord for point in closed for coord in point]),
            fill=outline,
            width=int(width * SUPERSAMPLE),
            joint="curve",
        )


def line(draw: ImageDraw.ImageDraw, points, fill, width):
    draw.line(
        scaled([coord for point in points for coord in point]),
        fill=fill,
        width=int(width * SUPERSAMPLE),
    )


def shade_inside(img: Image.Image, box, color, mask_box):
    """Pinta una forma y la recorta contra la silueta del cuerpo."""
    mask = Image.new("L", (CANVAS, CANVAS), 0)
    ImageDraw.Draw(mask).ellipse(scaled(mask_box), fill=255)
    layer = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    ImageDraw.Draw(layer).ellipse(scaled(box), fill=color)
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    img.alpha_composite(layer)


def eyes(draw, left, right, look=(0, 0), size=(24, 28)):
    width, height = size
    for cx in (left, right):
        ellipse(
            draw,
            [cx - width / 2, 52 - height / 2, cx + width / 2, 52 + height / 2],
            fill=(250, 253, 255, 255),
        )
        px = cx + look[0]
        py = 52 + look[1]
        ellipse(draw, [px - 7, py - 9, px + 7, py + 9], fill=PLAYER_OUTLINE)
        ellipse(draw, [px - 2, py - 5, px + 2, py - 1], fill=(255, 255, 255, 210))


def make_player() -> Image.Image:
    img = canvas()
    draw = ImageDraw.Draw(img)
    body = [12, 20, 116, 120]
    ellipse(draw, body, fill=PLAYER_BODY)
    shade_inside(img, [20, 84, 108, 124], PLAYER_DARK, body)
    shade_inside(img, [24, 24, 64, 60], PLAYER_LIGHT, body)
    ellipse(draw, body, outline=PLAYER_OUTLINE, width=7)
    eyes(draw, 46, 82)
    # Cinturón/arnés simple
    line(draw, [(30, 96), (98, 96)], PLAYER_OUTLINE, 5)
    ellipse(draw, [58, 88, 72, 104], fill=(255, 227, 110, 255), outline=PLAYER_OUTLINE, width=4)
    return img


def star_points(cx, cy, outer, inner, points, rotation=-math.pi / 2):
    result = []
    for index in range(points * 2):
        radius = outer if index % 2 == 0 else inner
        angle = rotation + math.pi * index / points
        result.append((cx + radius * math.cos(angle), cy + radius * math.sin(angle)))
    return result


def make_enemy(ranged: bool) -> Image.Image:
    img = canvas()
    draw = ImageDraw.Draw(img)
    body_color = RANGED_BODY if ranged else ENEMY_BODY
    dark_color = RANGED_DARK if ranged else ENEMY_DARK
    if ranged:
        ellipse(draw, [8, 8, 120, 120], fill=(80, 40, 140, 70))
    outline = scaled([64 - 46, 64 - 46, 64 + 46, 64 + 46])
    ImageDraw.Draw(img).ellipse(outline, fill=body_color)
    shade_inside(img, [18, 70, 110, 120], dark_color, [18, 18, 110, 110])
    points = star_points(64, 64, 58, 45, 10)
    polygon(draw, points, fill=body_color)
    polygon(draw, points, outline=ENEMY_OUTLINE, width=6)
    if ranged:
        # Un solo ojo y antena
        ellipse(draw, [42, 40, 86, 84], fill=(250, 253, 255, 255), outline=ENEMY_OUTLINE, width=5)
        ellipse(draw, [58, 56, 70, 68], fill=ENEMY_OUTLINE)
        line(draw, [(64, 16), (64, 6)], ENEMY_OUTLINE, 6)
        ellipse(draw, [56, 0, 72, 16], fill=(255, 220, 120, 255), outline=ENEMY_OUTLINE, width=4)
    else:
        eyes(draw, 48, 80, size=(22, 26))
        # Cejas enojadas
        line(draw, [(34, 36), (58, 46)], ENEMY_OUTLINE, 6)
        line(draw, [(94, 36), (70, 46)], ENEMY_OUTLINE, 6)
        # Boca
        line(draw, [(52, 82), (64, 90), (76, 82)], ENEMY_OUTLINE, 5)
    return img


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    sprites = {
        "player.png": make_player(),
        "enemy.png": make_enemy(False),
        "enemy_ranged.png": make_enemy(True),
    }
    for name, image in sprites.items():
        path = os.path.join(OUT_DIR, name)
        image.resize((SIZE, SIZE), Image.LANCZOS).save(path)
        print("guardado", path)


if __name__ == "__main__":
    main()
