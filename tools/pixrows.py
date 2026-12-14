#!/data/data/com.termux/files/usr/bin/python3
# linhas com muitos pixels coloridos (fotos): ajuda a achar miniaturas
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pix import load, px

f = sys.argv[1]
w, h, d = load(f)
for y in range(0, h, 4):
    n = 0
    for x in range(0, w, 4):
        r, g, b = px(d, w, x, y)
        if max(r, g, b) - min(r, g, b) > 45:
            n += 1
    if n > (int(sys.argv[2]) if len(sys.argv) > 2 else 40):
        print(y, n)
