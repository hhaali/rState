from PIL import Image, ImageOps
import sys
import os

IN = os.path.join(os.path.dirname(__file__), '..', 'assets', 'icon', 'rState_icon.png')
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'icon', 'rState_icon_round.png')

if not os.path.exists(IN):
    print('Input icon not found:', IN)
    sys.exit(1)

print('Loading', IN)
img = Image.open(IN).convert('RGBA')
# Make square by cropping center
w,h = img.size
s = min(w,h)
left = (w - s)//2
top = (h - s)//2
img = img.crop((left, top, left+s, top+s))
# Resize up to 1024 for launcher quality
size = 1024
if s != size:
    img = img.resize((size,size), Image.LANCZOS)

# Create mask
mask = Image.new('L', (size,size), 0)
from PIL import ImageDraw
draw = ImageDraw.Draw(mask)
draw.ellipse((0,0,size-1,size-1), fill=255)

# Apply mask
output = Image.new('RGBA', (size,size), (0,0,0,0))
output.paste(img, (0,0), mask=mask)

# Ensure output dir exists
os.makedirs(os.path.dirname(OUT), exist_ok=True)
output.save(OUT, format='PNG')
print('Saved round icon to', OUT)
