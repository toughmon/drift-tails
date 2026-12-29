"""재질 텍스처를 만든다. 전부 수식으로 그린 것이라 외부 그림이 섞이지 않는다.

실행: python tools/make_textures.py   (numpy, scipy, Pillow 필요)

surfaces.png  512px 타일 12장을 가로 3 x 세로 4 로 이어 붙인 그림. Godot 이 Texture2DArray 로 읽는다.
              R, G = 노멀, B = 밝기(0.5 가 그대로), A = 높이
noise.png     R = 큰 얼룩, G = 중간 얼룩, B = 뭉게구름, A = 가느다란 금
모든 타일은 상하좌우가 이어진다. 층의 순서는 shaders/surface_kinds.gdshaderinc 와 같아야 한다.
"""
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

N = 512
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")
Y, X = np.mgrid[0:N, 0:N] / N


def norm(a):
    a = a - a.min()
    return a / max(a.max(), 1e-9)


def level(a):
    """평균 0, 표준편차 1"""
    return (a - a.mean()) / max(a.std(), 1e-9)


def noise(seed, lo, hi, slope=1.0, stretch=(1.0, 1.0), n=N):
    """이어지는 잡음. 한 타일에 lo ~ hi 번 출렁인다. stretch 로 한쪽을 길게 늘인다 (x, y)."""
    rng = np.random.default_rng(seed)
    f = np.fft.fft2(rng.standard_normal((n, n)))
    k = np.fft.fftfreq(n) * n
    kx, ky = np.meshgrid(k * stretch[0], k * stretch[1])
    r = np.hypot(kx, ky)
    r[0, 0] = 1.0
    band = r ** -slope * np.exp(-(r / hi) ** 4) * (1.0 - np.exp(-(r / lo) ** 4))
    band[0, 0] = 0.0
    return level(np.fft.ifft2(f * band).real)


def cells(seed, count, warp=0.0):
    """보로노이. (가장 가까운 거리, 두 번째 거리, 칸 번호). 거리는 칸 평균 폭을 1로 잰다."""
    rng = np.random.default_rng(seed)
    side = int(np.sqrt(count))
    gy, gx = np.mgrid[0:side, 0:side]
    pts = (np.stack([gx, gy], -1).reshape(-1, 2) + rng.random((side * side, 2)) * 0.92) / side
    q = np.stack([X, Y], -1).reshape(-1, 2)
    if warp:
        q = q + np.stack([noise(seed + 1, 2, 24, 1.4), noise(seed + 2, 2, 24, 1.4)], -1).reshape(-1, 2) * warp
    d, i = cKDTree(pts % 1.0, boxsize=1.0).query(q % 1.0, k=2)
    return d[:, 0].reshape(N, N) * side, d[:, 1].reshape(N, N) * side, i[:, 0].reshape(N, N)


def pack(height, tone, bump):
    """높이에서 노멀을 뽑아 네 채널로 묶는다"""
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * bump
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * bump
    inv = 1.0 / np.sqrt(gx * gx + gy * gy + 1.0)
    img = np.stack([-gx * inv * 0.5 + 0.5, gy * inv * 0.5 + 0.5, np.clip(tone, 0, 1), np.clip(height, 0, 1) * 0.98 + 0.02], -1)
    # 6비트로 줄여 파일을 가볍게 한다. 화면에서는 차이가 보이지 않는다.
    return (np.round(np.clip(img, 0, 1) * 63) / 63 * 255).astype(np.uint8)


def splat(seed, count, shape, size, spread=1.0, sharp=2):
    """조각을 겹겹이 뿌린다. (높이 = 쌓인 순서, 조각마다 다른 밝기, 조각 안의 결)"""
    rng = np.random.default_rng(seed)
    n = N * sharp
    order = Image.new("F", (n, n), 0.0)
    tone = Image.new("F", (n, n), 0.5)
    do, dt = ImageDraw.Draw(order), ImageDraw.Draw(tone)
    for i in range(count):
        c = rng.random(2) * n
        a = rng.random() * 2 * np.pi * spread
        s = size * sharp * rng.uniform(0.65, 1.3)
        light = float(np.clip(rng.normal(0.5, 0.15), 0.1, 0.95))
        parts = shape(rng)
        ca, sa = np.cos(a), np.sin(a)
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                if not (-2 * s < c[0] + ox < n + 2 * s and -2 * s < c[1] + oy < n + 2 * s):
                    continue
                for poly, shade in parts:
                    pts = [(c[0] + ox + (x * ca - y * sa) * s, c[1] + oy + (x * sa + y * ca) * s) for x, y in poly]
                    do.polygon(pts, fill=(0.15 + 0.85 * i / count) * (0.88 + 0.12 * shade))
                    dt.polygon(pts, fill=float(np.clip(light * shade, 0, 1)))
    shrink = lambda im: np.asarray(im, dtype=np.float64).reshape(N, sharp, N, sharp).mean((1, 3))
    return shrink(order), shrink(tone)


# --- 타일 12장 -----------------------------------------------------------------

def asphalt():
    d, d2, i = cells(1, 72 * 72, 0.0025)
    rng = np.random.default_rng(2)
    stone = rng.random(i.max() + 1)
    gap = np.clip((d2 - d) * 2.6, 0, 1)
    height = gap ** 0.6 * (0.35 + 0.65 * stone[i]) + noise(3, 40, 200, 0.4) * 0.05
    tone = 0.5 + (stone[i] - 0.5) * 0.34 * gap - (1 - gap) * 0.13 + noise(4, 2, 12, 1.0) * 0.022
    bright = stone[i] > 0.965
    tone = np.where(bright & (gap > 0.6), 0.8, tone)
    return pack(norm(height), tone, 1.5)


def blade(rng):
    bend = rng.uniform(-0.35, 0.35)
    return [([(-0.09, 0), (0.0, 0), (bend * 0.4, 0.55), (bend, 1.0), (bend * 0.4 - 0.08, 0.55)], 1.12),
            ([(0.0, 0), (0.09, 0), (bend * 0.4 + 0.08, 0.55), (bend, 1.0), (bend * 0.4, 0.55)], 0.88)]


def grass():
    order, tone = splat(11, 5200, blade, 26)
    tone = 0.5 + (tone - 0.5) * 0.85 + (order - 0.6) * 0.34 + noise(12, 2, 10, 1.0) * 0.03
    return pack(gaussian_filter(order, 0.6, mode="wrap"), tone, 1.6)


def rock():
    d, d2, i = cells(21, 26, 0.016)
    e, e2, j = cells(24, 180, 0.01)
    rng = np.random.default_rng(23)
    facet = rng.random(i.max() + 1)[i] * 0.5 + rng.random(j.max() + 1)[j] * 0.25
    crack = np.clip((d2 - d) * 5.0, 0, 1) ** 0.5 * np.clip((e2 - e) * 6.0 + 0.45, 0, 1)
    rough = noise(26, 3, 180, 1.35)
    height = norm(facet * 0.7 + crack * 0.6 + rough * 0.16)
    tone = 0.5 + rough * 0.075 + (facet - 0.38) * 0.3 - (1 - crack) * 0.24
    return pack(height, tone, 5.0)


def snow():
    soft = noise(31, 2, 26, 1.7)
    grain = noise(32, 90, 256, 0.0)
    height = norm(soft + grain * 0.07)
    tone = 0.5 + soft * 0.03 + grain * 0.018
    glint = np.random.default_rng(33).random((N, N)) > 0.9975
    tone = np.where(glint, 1.0, tone)
    return pack(height, tone, 2.4)


def wood():
    warp = noise(41, 1, 6, 1.6, (1.0, 5.0)) * 0.035
    u = X + warp
    ring = np.abs(np.sin((u * 9 + 0.35 * np.sin(u * 2 * np.pi * 2)) * np.pi)) ** 0.7
    fibre = noise(42, 30, 250, 0.5, (1.0, 14.0))
    pore = np.clip(noise(43, 50, 250, 0.0, (1.0, 18.0)) - 1.5, 0, 1)
    height = norm(ring * 0.5 + fibre * 0.13 - pore * 0.5)
    tone = 0.5 + (ring - 0.65) * 0.3 + fibre * 0.05 - pore * 0.28
    return pack(height, tone, 1.5)


def concrete():
    stain = noise(51, 1.5, 40, 1.5)
    grain = noise(52, 60, 256, 0.2)
    d, d2, i = cells(53, 900)
    pit = np.where(np.random.default_rng(54).random(i.max() + 1)[i] > 0.95, np.clip(1 - d * 5.0, 0, 1), 0)
    height = norm(stain * 0.12 + grain * 0.05 - pit * 0.7)
    tone = 0.5 + stain * 0.045 + grain * 0.024 - pit * 0.12
    return pack(height, tone, 1.3)


def maple(rng):
    tips = []
    for k in range(5):
        a = (k - 2) * 1.05 + np.pi / 2
        reach = [0.62, 0.92, 1.05, 0.92, 0.62][k]
        for da, r in ((-0.36, 0.42), (-0.12, 0.66), (0.0, 1.0), (0.12, 0.66), (0.36, 0.42)):
            tips.append((np.cos(a + da) * reach * r, np.sin(a + da) * reach * r))
    tips.append((0.03, -0.5))
    tips.append((-0.03, -0.5))
    return [(tips, 1.0), ([(-0.018, -0.45), (0.018, -0.45), (0.0, 0.9)], 0.78), ([(0.0, 0.0), (0.78, 0.28), (0.76, 0.34)], 0.8), ([(0.0, 0.0), (-0.78, 0.28), (-0.76, 0.34)], 0.8)]


def litter():
    order, tone = splat(61, 1500, maple, 21)
    tone = 0.5 + (tone - 0.5) * 1.25 + (order - 0.6) * 0.3
    return pack(gaussian_filter(order, 0.7, mode="wrap"), tone, 2.6)


def gravel():
    big, big2, i = cells(71, 34 * 34, 0.004)
    small, small2, j = cells(72, 90 * 90)
    rng = np.random.default_rng(73)
    a, b = rng.random(i.max() + 1)[i], rng.random(j.max() + 1)[j]
    pebble = np.where(a > 0.55, np.clip(1 - big * 1.7, 0, 1) ** 0.5, 0)
    sand = np.clip((small2 - small) * 2, 0, 1)
    height = norm(np.maximum(pebble * 0.9, sand * 0.22 + noise(74, 2, 20, 1.5) * 0.06))
    tone = np.where(pebble > 0.18, 0.36 + a * 0.3, 0.5 + (b - 0.5) * 0.16 - (1 - sand) * 0.05)
    return pack(height, tone, 2.4)


def metal():
    brush = noise(81, 40, 256, 0.1, (12.0, 1.0))
    d, d2, i = cells(82, 14 * 14, 0.02)
    flake = np.random.default_rng(83).random(i.max() + 1)[i]
    scratch = np.clip(noise(84, 30, 256, 0.0, (1.0, 30.0)) - 2.3, 0, 1)
    height = norm(brush * 0.08 - scratch * 0.8)
    tone = 0.5 + brush * 0.035 + (flake - 0.5) * 0.1 + scratch * 0.3
    return pack(height, tone, 0.55)


def bark():
    ridge = 1 - np.abs(noise(91, 7, 60, 0.9, (1.0, 5.0))) * 0.75
    split = np.clip(noise(92, 5, 30, 0.8, (3.0, 1.0)) - 1.0, 0, 1)
    height = norm(np.clip(ridge, 0, 1) - split * 0.4 + noise(93, 60, 256, 0.2) * 0.05)
    tone = 0.24 + height * 0.42
    return pack(gaussian_filter(height, 0.7, mode="wrap"), tone, 3.0)


def shingle():
    rows, cols = 8, 8
    rng = np.random.default_rng(101)
    r = (Y * rows).astype(int) % rows
    x = (X * cols + 0.5 * (r % 2)) % cols
    c = x.astype(int)
    fy, fx = Y * rows % 1.0, x % 1.0
    drop = rng.uniform(-0.06, 0.06, (rows, cols))[r, c]
    edge = np.clip(np.minimum(fx, 1 - fx) * 16, 0, 1) * np.clip((1.0 + drop - fy) * 10, 0, 1)
    height = norm((0.25 + 0.6 * fy) * edge + noise(102, 30, 200, 0.6, (1.0, 6.0)) * 0.03)
    tone = 0.5 + (rng.random((rows, cols))[r, c] - 0.5) * 0.28 - (1 - edge) * 0.3 + (fy - 0.5) * 0.12 + noise(103, 30, 200, 0.4, (1.0, 6.0)) * 0.03
    return pack(gaussian_filter(height, 0.6, mode="wrap"), tone, 3.2)


def ice():
    d, d2, _ = cells(111, 9, 0.06)
    e, e2, _ = cells(114, 70, 0.04)
    vein = np.clip(1 - (d2 - d) * 16, 0, 1) + 0.55 * np.clip(1 - (e2 - e) * 14, 0, 1) * (noise(117, 1, 5, 1.0) > 0.1)
    cloud = noise(118, 2, 40, 1.4)
    height = norm(cloud * 0.12 - np.clip(vein, 0, 1) * 0.35)
    tone = 0.46 + cloud * 0.045 + np.clip(vein, 0, 1) * 0.42
    return pack(gaussian_filter(height, 0.8, mode="wrap"), tone, 1.2)


LAYERS = [asphalt, grass, rock, snow, wood, concrete, litter, gravel, metal, bark, shingle, ice]


def noises():
    big = norm(np.clip(noise(201, 1.2, 60, 1.5), -2.4, 2.4))
    mid = norm(np.clip(noise(202, 5, 160, 1.1), -2.4, 2.4))
    puff = np.zeros((N, N))
    for k, (count, weight) in enumerate(((30, 1.0), (130, 0.5), (560, 0.25), (2300, 0.12))):
        d, _, _ = cells(210 + k, count, 0.015)
        puff += weight * np.clip(1.15 - d, 0, 1)
    puff = norm(norm(puff) * 0.75 + norm(noise(220, 1.5, 14, 1.4)) * 0.6)
    line = np.abs(noise(230, 2, 34, 1.25))
    crack = np.clip(1 - line * 13, 0, 1) * np.clip(noise(231, 1, 5, 1.0) + 0.3, 0, 1)
    img = np.stack([big, mid, puff, np.clip(crack, 0, 1) * 0.98 + 0.02], -1)
    return (np.round(img * 127) / 127 * 255).astype(np.uint8)


def main():
    os.makedirs(OUT, exist_ok=True)
    sheet = Image.new("RGBA", (N * 3, N * 4))
    for i, make in enumerate(LAYERS):
        sheet.paste(Image.fromarray(make(), "RGBA"), (i % 3 * N, i // 3 * N))
    for name, img in (("surfaces", sheet), ("noise", Image.fromarray(noises(), "RGBA"))):
        path = os.path.join(OUT, name + ".png")
        img.save(path, optimize=True)
        print(name, img.size, os.path.getsize(path) // 1024, "KB")


if __name__ == "__main__":
    main()
