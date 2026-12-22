#!/usr/bin/env python3
# 纯标准库生成 App 图标 PNG（蓝紫渐变 + 白色闪电），Mac/Linux 都能跑，不依赖 PIL
import struct, sys, zlib, os

BOLT = [(0.57,0.07),(0.27,0.55),(0.455,0.55),(0.39,0.93),(0.75,0.41),(0.545,0.41)]
C1 = (0x0A,0x84,0xFF)   # 蓝
C2 = (0xBF,0x5A,0xF2)   # 紫

def inside(x, y):
    c = False
    j = len(BOLT)-1
    for i in range(len(BOLT)):
        xi, yi = BOLT[i]; xj, yj = BOLT[j]
        if ((yi > y) != (yj > y)) and (x < (xj-xi)*(y-yi)/(yj-yi)+xi):
            c = not c
        j = i
    return c

def png(path, size):
    ss = 3 if size <= 200 else 1  # 超采样抗锯齿，大图不用
    raw = bytearray()
    for py in range(size):
        raw.append(0)
        for px in range(size):
            r = g = b = 0.0
            for sy in range(ss):
                for sx in range(ss):
                    x = (px + (sx+0.5)/ss) / size
                    y = (py + (sy+0.5)/ss) / size
                    t = (x + y) / 2
                    cr = C1[0]+(C2[0]-C1[0])*t
                    cg = C1[1]+(C2[1]-C1[1])*t
                    cb = C1[2]+(C2[2]-C1[2])*t
                    if inside(x, y):
                        cr, cg, cb = 255, 255, 255
                    r += cr; g += cg; b += cb
            n = ss*ss
            raw += bytes((int(r/n), int(g/n), int(b/n)))
    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag+data) & 0xffffffff)
    data = (b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
            + chunk(b"IEND", b""))
    with open(path, "wb") as f:
        f.write(data)

out = sys.argv[1] if len(sys.argv) > 1 else "."
if out.endswith(".png"):
    # 单文件模式：build-mac.sh 生成 appiconset 的 1024 universal 图标
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    png(out, 1024)
    print(out, 1024)
else:
    os.makedirs(out, exist_ok=True)
    for name, size in [("AppIcon60x60@2x.png",120),("AppIcon60x60@3x.png",180),
                       ("AppIcon76x76@2x.png",152),("AppIcon83.5x83.5@2x.png",167),
                       ("AppIcon1024.png",1024)]:
        png(os.path.join(out, name), size)
        print(name, size)
