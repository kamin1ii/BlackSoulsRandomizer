# Draws the overlay's card art into game/overlay, the checker back, the suits on it, the corner pips and the slain slash
# python tools/build_cards.py
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parent.parent / "game" / "overlay"
FONT = r"C:\Windows\Fonts\seguisym.ttf"
RED = (128, 16, 16, 255)
BLACK = (0, 0, 0, 255)
WHITE = (255, 255, 255, 255)
SUITS = ["\u2660", "\u2665", "\u2663", "\u2666"]
RED_SUITS = [False, True, False, True]
CHECKER_CELL = 10
BACK_SUIT_SIZE = 32
MINI_SUIT_SIZE = 22
PIP_SIZE = 12
SHADOW_BLUR = 1.5
# the slash is drawn at a room card's size and stretched to fit
SLAIN_SIZE = (92, 60)
SLAIN_ANGLE = 52
SLAIN_THICKNESS = 5


def checker():
    image = Image.new("RGBA", (CHECKER_CELL * 2, CHECKER_CELL * 2), RED)
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, CHECKER_CELL - 1, CHECKER_CELL - 1), fill=BLACK)
    draw.rectangle((CHECKER_CELL, CHECKER_CELL, CHECKER_CELL * 2 - 1, CHECKER_CELL * 2 - 1), fill=BLACK)
    return image


def glyph(text, size, colour, shadow):
    font = ImageFont.truetype(FONT, size)
    pad = 4 if shadow else 1
    left, top, right, bottom = font.getbbox(text)
    width = right - left + pad * 2
    height = bottom - top + pad * 2
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    spot = (pad - left, pad - top)
    if shadow:
        dark = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        ImageDraw.Draw(dark).text(spot, text, font=font, fill=BLACK)
        image = Image.alpha_composite(image, dark.filter(ImageFilter.GaussianBlur(SHADOW_BLUR)))
    ImageDraw.Draw(image).text(spot, text, font=font, fill=colour)
    return image


def slain():
    width, height = SLAIN_SIZE
    image = Image.new("RGBA", SLAIN_SIZE, (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    # a bar wider than the card through its middle, tilted up to the right
    reach = width * 0.6
    dx = math.cos(math.radians(SLAIN_ANGLE)) * reach
    dy = math.sin(math.radians(SLAIN_ANGLE)) * reach
    cx = width / 2
    cy = height * 0.46 + SLAIN_THICKNESS / 2
    draw.line((cx - dx, cy + dy, cx + dx, cy - dy), fill=RED, width=SLAIN_THICKNESS)
    return image


def main():
    checker().save(OUT / "card_checker.png")
    for i, suit in enumerate(SUITS):
        glyph(suit, BACK_SUIT_SIZE, WHITE, True).save(OUT / f"card_suit{i}.png")
        glyph(suit, MINI_SUIT_SIZE, WHITE, True).save(OUT / f"mini_suit{i}.png")
        pip_colour = RED if RED_SUITS[i] else BLACK
        glyph(suit, PIP_SIZE, pip_colour, False).save(OUT / f"card_pip{i}.png")
    slain().save(OUT / "card_slain.png")
    print("card art written to", OUT)


if __name__ == "__main__":
    main()
