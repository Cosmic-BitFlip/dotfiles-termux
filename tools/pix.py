#!/data/data/com.termux/files/usr/bin/python3
# análise de PPM do harness: cores, áreas e diferenças (sem GUI)
# uso: pix.py info a.ppm            -> tamanho + cores mais comuns
#      pix.py diff a.ppm b.ppm      -> retângulo alterado + % de pixels
#      pix.py row a.ppm y           -> cor dominante da linha y
#      pix.py box a.ppm x0 y0 x1 y1 -> histograma do retângulo
import sys
from collections import Counter


def load(p):
    f = open(p, 'rb')
    assert f.readline().strip() == b'P6', 'PPM P6 esperado'
    line = f.readline()
    while line.startswith(b'#'):
        line = f.readline()
    w, h = map(int, line.split())
    f.readline()
    d = f.read()
    return w, h, d


def px(d, w, x, y):
    i = (y * w + x) * 3
    return d[i:i + 3]


def main():
    cmd = sys.argv[1]
    if cmd == 'info':
        w, h, d = load(sys.argv[2])
        c = Counter(px(d, w, x, y) for y in range(0, h, 4) for x in range(0, w, 4))
        print(w, 'x', h)
        for v, n in c.most_common(8):
            print('  #%02x%02x%02x' % tuple(v), n)
    elif cmd == 'diff':
        w, h, a = load(sys.argv[2])
        _, _, b = load(sys.argv[3])
        x0, y0, x1, y1, n = w, h, -1, -1, 0
        for y in range(0, h, 2):
            for x in range(0, w, 2):
                if px(a, w, x, y) != px(b, w, x, y):
                    n += 1
                    x0 = min(x0, x); y0 = min(y0, y)
                    x1 = max(x1, x); y1 = max(y1, y)
        pct = 100.0 * n / ((w // 2) * (h // 2))
        if n:
            print('mudou %.1f%%  caixa x=%d..%d y=%d..%d' % (pct, x0, x1, y0, y1))
        else:
            print('idênticas')
    elif cmd == 'row':
        w, h, d = load(sys.argv[2])
        y = int(sys.argv[3])
        c = Counter(px(d, w, x, y) for x in range(w))
        print(y, ' '.join('#%02x%02x%02x:%d' % (v[0], v[1], v[2], n) for v, n in c.most_common(4)))
    elif cmd == 'box':
        w, h, d = load(sys.argv[2])
        x0, y0, x1, y1 = map(int, sys.argv[3:7])
        c = Counter(px(d, w, x, y) for y in range(y0, min(y1, h)) for x in range(x0, min(x1, w)))
        print(' '.join('#%02x%02x%02x:%d' % (v[0], v[1], v[2], n) for v, n in c.most_common(8)))
    else:
        sys.exit('comando? info|diff|row|box')


if __name__ == '__main__':
    main()
