"""All the marks of every kind over their own tiles, with Russian names: one picture to look at."""
import sys
sys.argv, out = [sys.argv[0], "/tmp/work/_none.png", "soil"], sys.argv[1]
import sheet as SH
from PIL import Image, ImageDraw, ImageFont
F = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 34)
N = {"rock": "Камень и руды", "scree": "Осыпь", "basalt": "Базальт", "ash": "Пепел", "soil": "Земля", "turf": "Дёрн", "moss": "Мох",
     "peat": "Торф", "mycelium": "Грибница", "sand": "Песок", "clay": "Глина", "salt": "Соль", "snow": "Снег", "ice": "Лёд", "reef": "Риф"}
cells = []
for k, t in N.items():
    r = SH.row(k)
    d = ImageDraw.Draw(r)
    d.rectangle((8 * 22 * 4, 34 * 4, r.width, r.height), fill=(24, 24, 28))
    d.text((8 * 22 * 4 + 20, 34 * 4 + 20), t, font=F, fill=(240, 236, 224))
    d.text((8 * 22 * 4 + 20, 34 * 4 + 70), "слева верх,", font=F, fill=(150, 146, 138)) if False else None
    cells.append(r)
W, H, G = cells[0].width, cells[0].height, 24
S = Image.new("RGB", (3 * W + 2 * G, 5 * (H + G)), (24, 24, 28))
for n, c in enumerate(cells):
    S.paste(c, ((n % 3) * (W + G), (n // 3) * (H + G)))
S.save(out); print(S.size)
