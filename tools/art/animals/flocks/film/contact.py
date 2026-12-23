import sys, glob
from PIL import Image
name, cols, scale = sys.argv[1], int(sys.argv[2]), float(sys.argv[3])
pick = sys.argv[4].split(',') if len(sys.argv) > 4 else None
fs = sorted(glob.glob('/tmp/w/film_out/%s/*.jpg' % name))
if pick: fs = [f for f in fs if str(int(f.split('/')[-1][:4])) in pick]
ims = [Image.open(f) for f in fs]
w, h = int(ims[0].width * scale), int(ims[0].height * scale)
out = Image.new('RGB', (w * cols, h * ((len(ims) + cols - 1) // cols)))
for i, im in enumerate(ims): out.paste(im.resize((w, h), Image.LANCZOS if scale < 1 else Image.NEAREST), ((i % cols) * w, (i // cols) * h))
out.save('/tmp/w/film_out/%s_sheet.png' % name); print(out.size, len(ims))
