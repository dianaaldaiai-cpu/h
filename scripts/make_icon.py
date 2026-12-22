"""Generates an original Fakare app icon: an abstract liquid-glass droplet
mark on a gradient backdrop. Not a copy of any existing app's icon."""
from PIL import Image, ImageDraw, ImageFilter
import math

SIZE = 1024
img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))

# background gradient: deep indigo -> teal
bg = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 255))
top = (33, 42, 92)
bottom = (24, 150, 170)
for y in range(SIZE):
    t = y / SIZE
    r = int(top[0] + (bottom[0] - top[0]) * t)
    g = int(top[1] + (bottom[1] - top[1]) * t)
    b = int(top[2] + (bottom[2] - top[2]) * t)
    ImageDraw.Draw(bg).line([(0, y), (SIZE, y)], fill=(r, g, b, 255))

# soft radial highlight top-left
highlight = Image.new("L", (SIZE, SIZE), 0)
hd = ImageDraw.Draw(highlight)
hd.ellipse([-SIZE*0.3, -SIZE*0.3, SIZE*0.9, SIZE*0.9], fill=90)
highlight = highlight.filter(ImageFilter.GaussianBlur(220))
white_layer = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 255))
bg = Image.composite(white_layer, bg, highlight)

# central "liquid glass" droplet / compass-free abstract mark:
# a rounded teardrop shape made of two overlapping translucent circles
mark = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
md = ImageDraw.Draw(mark)

cx, cy = SIZE * 0.5, SIZE * 0.52
r1 = SIZE * 0.26
r2 = SIZE * 0.18

# back circle (soft)
md.ellipse([cx - r1, cy - r1, cx + r1, cy + r1], fill=(255, 255, 255, 60))
# front glass circle
md.ellipse([cx - r2 * 1.15, cy - r2 * 1.15 - SIZE*0.02, cx + r2 * 1.15, cy + r2 * 1.15 - SIZE*0.02],
           fill=(255, 255, 255, 215))

mark = mark.filter(ImageFilter.GaussianBlur(2))

# thin rim ring around the front glass circle
rim = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
rd = ImageDraw.Draw(rim)
rr = r2 * 1.15
rd.ellipse([cx - rr, cy - rr - SIZE*0.02, cx + rr, cy + rr - SIZE*0.02],
           outline=(255, 255, 255, 230), width=int(SIZE*0.012))

# small bright specular highlight
spec = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
sd = ImageDraw.Draw(spec)
sx, sy = cx - rr * 0.35, cy - rr * 0.45 - SIZE*0.02
sd.ellipse([sx - SIZE*0.05, sy - SIZE*0.03, sx + SIZE*0.05, sy + SIZE*0.03], fill=(255, 255, 255, 235))
spec = spec.filter(ImageFilter.GaussianBlur(10))

out = Image.alpha_composite(bg, mark)
out = Image.alpha_composite(out, rim)
out = Image.alpha_composite(out, spec)

out.convert("RGB").save("Fakare/Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png", "PNG")
print("icon written")
