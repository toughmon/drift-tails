"""concept/items-8-icons.webp 에서 아이템 아이콘을 잘라 assets/icons/ 로 저장한다.
사용: python tools/crop_icons.py   (Pillow 필요)
배경(남색 카드)을 투명하게 빼서 HUD 버튼 위에 바로 얹을 수 있게 만든다."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "concept" / "items-8-icons.webp"
OUT = ROOT / "assets" / "icons"

# 카드 안쪽 좌표 (왼쪽, 위, 오른쪽, 아래)
CARDS = {
    "chili": (45, 300, 385, 670),
    "bubble": (440, 330, 770, 660),
    "honey": (830, 355, 1165, 695),
    "plane": (50, 915, 380, 1275),
    "magnet": (1225, 340, 1535, 685),
    "oil": (440, 905, 765, 1280),
    "spring": (830, 890, 1160, 1300),
    "clock": (1215, 885, 1540, 1280),
}

def cut(img, box):
    card = img.crop(box).convert("RGBA")
    w, h = card.size
    side = max(w, h)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    # 둥근 사각형 마스크: 카드 배경째로 쓰되 모서리만 부드럽게
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((6, 6, w - 6, h - 6), 60, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(4))
    px, mk = card.load(), mask.load()
    for y in range(h):
        for x in range(w):
            r, g, b, _ = px[x, y]
            # 배경은 어둡고 채도가 낮은 남색 → 거리로 알파를 정한다
            d = abs(r - 44) + abs(g - 57) + abs(b - 76)
            a = max(0, min(255, (d - 34) * 6))
            px[x, y] = (r, g, b, a * mk[x, y] // 255)
    sq.paste(card, ((side - w) // 2, (side - h) // 2))
    return sq.resize((256, 256), Image.LANCZOS)

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(SRC).convert("RGB")
    for name, box in CARDS.items():
        cut(sheet, box).save(OUT / f"{name}.png")
        print("saved", name)
