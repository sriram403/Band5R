"""The picture the game opens with: FindingNaresh/scenes/boot_picture.png.
The name stands where the title menu puts it (MenuScreen._title), so nothing jumps."""
import os
from PIL import Image, ImageDraw, ImageFont

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../FindingNaresh/scenes/boot_picture.png")


def face(size, weight):
    f = ImageFont.truetype("bahnschrift.ttf", size)
    f.set_variation_by_axes([weight, 100])
    return f


im = Image.new("RGB", (1600, 900), (0, 0, 0))
d = ImageDraw.Draw(im)
big = face(74, 700)
d.text((70, 92), "FINDING", (245, 245, 247), font=big)
d.text((70, 164), "NARESH", (245, 245, 247), font=big)
d.text((74, 262), "Bessi and the 5 Roses", (189, 191, 199), font=face(22, 400))
d.rectangle((74, 330, 133, 333), fill=(219, 31, 41))      # Start.gd, LINE and MARK
im.save(out, optimize=True)
