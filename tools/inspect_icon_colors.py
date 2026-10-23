from PIL import Image
import glob

paths = sorted(glob.glob(
    r"C:\Users\omar\.cursor\projects\c-Users-omar-Desktop-nadara-mobile\assets\*image-15bd8403*.png"
))
im = Image.open(paths[-1]).convert("RGBA")
w, h = im.size
px = im.load()
print("size", w, h)
for y in range(0, h, 4):
    row = []
    for x in range(0, w, 4):
        r, g, b, a = px[x, y]
        row.append(f"{r:02x}{g:02x}{b:02x}")
    print(y, " ".join(row))
