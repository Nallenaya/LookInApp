"""Helper UI modern (Pillow TrueType font + ikon ID card + centang) & pembuka kamera cepat."""
import os
from functools import lru_cache

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont


def open_camera(cam_index=0):
    """Buka webcam secepat mungkin (prioritas CAP_DSHOW di Windows). Non-mirror by default."""
    backends = [cv2.CAP_DSHOW, cv2.CAP_ANY] if os.name == "nt" else [cv2.CAP_ANY]
    for backend in backends:
        cap = cv2.VideoCapture(cam_index, backend) if backend != cv2.CAP_ANY else cv2.VideoCapture(cam_index)
        if cap.isOpened():
            cap.set(cv2.CAP_PROP_BUFFERSIZE, 1)
            return cap
        cap.release()
    raise SystemExit(
        f"Kamera index {cam_index} gagal dibuka. Tutup aplikasi lain yang memakai kamera atau coba --cam 1."
    )


@lru_cache(maxsize=16)
def get_font(size=18, bold=False):
    candidates = (
        ["segoeuib.ttf", "arialbd.ttf", "calibrib.ttf", "DejaVuSans-Bold.ttf"]
        if bold
        else ["segoeui.ttf", "arial.ttf", "calibri.ttf", "DejaVuSans.ttf"]
    )
    for name in candidates:
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


def _text_shadow(draw, xy, text, font, fill, shadow=(0, 0, 0, 210)):
    x, y = xy
    for dx, dy in ((1, 1), (-1, 1), (1, -1), (0, 2)):
        draw.text((x + dx, y + dy), text, font=font, fill=shadow)
    draw.text((x, y), text, font=font, fill=fill)


def _draw_badge_icon(draw, cx, cy, status):
    """Gambar ikon kartu ID karyawan + lencana centang/silang/seru di (cx, cy)."""
    # Kartu ID (ukuran ~44x52)
    cw, ch = 42, 50
    x0, y0 = cx - cw // 2, cy - ch // 2
    x1, y1 = x0 + cw, y0 + ch
    draw.rounded_rectangle([x0, y0, x1, y1], radius=7, fill=(241, 245, 249, 245),
                           outline=(71, 85, 105, 255), width=3)
    # Klip atas
    draw.rounded_rectangle([cx - 8, y0 - 4, cx + 8, y0 + 5], radius=3, fill=(148, 163, 184, 255))
    # Siluet orang di dalam kartu
    draw.ellipse([cx - 7, y0 + 11, cx + 7, y0 + 25], fill=(245, 158, 11, 255))
    draw.pieslice([cx - 13, y0 + 25, cx + 13, y0 + 47], start=180, end=360, fill=(2, 132, 199, 255))

    # Lencana lingkaran status di pojok kanan bawah kartu
    bx, by, r = x1 - 2, y1 - 4, 13
    if status in ("verified", "ready"):
        bg = (34, 197, 94, 255)
        draw.ellipse([bx - r, by - r, bx + r, by + r], fill=bg, outline=(255, 255, 255, 240), width=2)
        draw.line([(bx - 6, by), (bx - 1, by + 5), (bx + 7, by - 5)], fill=(255, 255, 255, 255), width=3)
    elif status == "rejected":
        bg = (239, 68, 68, 255)
        draw.ellipse([bx - r, by - r, bx + r, by + r], fill=bg, outline=(255, 255, 255, 240), width=2)
        draw.line([(bx - 5, by - 5), (bx + 5, by + 5)], fill=(255, 255, 255, 255), width=3)
        draw.line([(bx + 5, by - 5), (bx - 5, by + 5)], fill=(255, 255, 255, 255), width=3)
    else:
        bg = (245, 158, 11, 255)
        draw.ellipse([bx - r, by - r, bx + r, by + r], fill=bg, outline=(255, 255, 255, 240), width=2)
        draw.line([(bx, by - 6), (bx, by + 2)], fill=(255, 255, 255, 255), width=3)
        draw.ellipse([bx - 2, by + 4, bx + 2, by + 8], fill=(255, 255, 255, 255))


def draw_webcam_overlay(
    bgr,
    header="",
    sub_msg="",
    footer="",
    box=None,
    status="scanning",
    badge_title="",
    badge_sub="",
    badge_extra="",
):
    """Render kotakan wajah, ikon ID + centang, font modern, dan HUD header/footer."""
    h_img, w_img = bgr.shape[:2]
    rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
    pil = Image.fromarray(rgb).convert("RGBA")
    overlay = Image.new("RGBA", pil.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)

    colors = {
        "verified": (34, 197, 94, 255),
        "ready": (34, 197, 94, 255),
        "rejected": (239, 68, 68, 255),
        "scanning": (245, 158, 11, 255),
    }
    accent = colors.get(status, (245, 158, 11, 255))

    f_head = get_font(18, bold=True)
    f_sub = get_font(15, bold=False)
    f_foot = get_font(14, bold=False)
    f_name = get_font(22, bold=True)
    f_stat = get_font(18, bold=True)
    f_small = get_font(13, bold=False)

    top_h = 64 if sub_msg else 40

    # Kotakan wajah + ikon + label (digambar sebelum HUD agar tidak menimpa teks HUD)
    if box is not None:
        x, y, bw, bh = box
        x1, y1 = max(0, x), max(0, y)
        x2, y2 = min(w_img - 1, x + bw), min(h_img - 1, y + bh)
        draw.rectangle([x1, y1, x2, y2], outline=accent, width=3)

        # Corner accents
        cl = max(14, min(28, bw // 5))
        for (px, py, dx, dy) in ((x1, y1, 1, 1), (x2, y1, -1, 1), (x1, y2, 1, -1), (x2, y2, -1, -1)):
            draw.line([(px, py), (px + dx * cl, py)], fill=accent, width=5)
            draw.line([(px, py), (px, py + dy * cl)], fill=accent, width=5)

        # Posisi badge (kanan atas kotak wajah; pindah ke kiri atau dalam kanan atas jika mepet)
        panel_w = 155
        if x2 + panel_w + 12 <= w_img:
            tx = x2 + 14
            bx_center = tx + 34
        elif x1 - panel_w - 12 >= 0:
            tx = max(10, x1 - panel_w)
            bx_center = tx + 34
        else:
            tx = max(10, x2 - panel_w - 12)
            bx_center = tx + 34

        by_center = max(top_h + 32, min(h_img - 120, y1 + 30))
        _draw_badge_icon(draw, bx_center, by_center, status)

        ly = by_center + 34
        if badge_title:
            _text_shadow(draw, (tx, ly), badge_title, f_name, accent)
            ly += 27
        if badge_sub:
            _text_shadow(draw, (tx, ly), badge_sub, f_stat, accent)
            ly += 23
        if badge_extra:
            _text_shadow(draw, (tx, ly), badge_extra, f_small, (226, 232, 240, 255))

    # HUD atas & bawah
    draw.rectangle([0, 0, w_img, top_h], fill=(15, 23, 42, 190))
    if header:
        _text_shadow(draw, (14, 9), header, f_head, (248, 250, 252, 255))
    if sub_msg:
        _text_shadow(draw, (14, 36), sub_msg, f_sub, accent)

    if footer:
        draw.rectangle([0, h_img - 34, w_img, h_img], fill=(15, 23, 42, 190))
        _text_shadow(draw, (14, h_img - 27), footer, f_foot, (226, 232, 240, 255))

    combined = Image.alpha_composite(pil, overlay).convert("RGB")
    return cv2.cvtColor(np.array(combined), cv2.COLOR_RGB2BGR)
