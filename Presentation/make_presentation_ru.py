#!/usr/bin/env python3
"""
XURA iOS Presentation Generator
Generates XURA_iOS_Presentation_RU.pptx — 12 slides, dark theme
Run: python3 make_presentation.py
"""

import os
from pptx import Presentation
from pptx.util import Inches, Pt, Emu
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN
from pptx.util import Inches, Pt
from pptx.oxml.ns import qn
from pptx.dml.color import RGBColor
import copy
from lxml import etree

# ── Constants ────────────────────────────────────────────────────────────────
_HERE  = os.path.dirname(os.path.abspath(__file__))          # …/XURA/Presentation
_XURA  = os.path.dirname(_HERE)                               # …/XURA
BASE   = os.path.dirname(_XURA)                               # …/XURA-iOS-2026
SHOTS  = os.path.join(_XURA, "screenshots")
LOGO   = os.path.join(BASE, "XURA_Logo_Transparent.png")
OUT    = os.path.join(BASE, "XURA_iOS_Presentation_RU.pptx")

W = Inches(13.333)   # 16:9 slide width
H = Inches(7.5)      # 16:9 slide height

# ── Brand palette ────────────────────────────────────────────────────────────
BLACK   = RGBColor(0x00, 0x00, 0x00)
BG      = RGBColor(0x09, 0x0D, 0x1A)   # dark navy — not pure black, screenshots visible
CARD    = RGBColor(0x12, 0x18, 0x2A)   # slightly lighter than BG for cards
CARD2   = RGBColor(0x0E, 0x13, 0x22)
BORDER  = RGBColor(0x1E, 0x2E, 0x42)
CYAN    = RGBColor(0x00, 0xD4, 0xFF)
MAGENTA = RGBColor(0xFF, 0x00, 0xA0)
GOLD    = RGBColor(0xFF, 0xD7, 0x00)
PURPLE  = RGBColor(0x8B, 0x5C, 0xF6)
ORANGE  = RGBColor(0xFF, 0x6B, 0x35)
GREEN   = RGBColor(0x10, 0xB9, 0x81)
WHITE   = RGBColor(0xFF, 0xFF, 0xFF)
LGRAY   = RGBColor(0x94, 0xA3, 0xB8)
DGRAY   = RGBColor(0x1C, 0x26, 0x38)


# ── Helpers ──────────────────────────────────────────────────────────────────

def new_slide(prs, layout_idx=6):
    """Add blank slide."""
    layout = prs.slide_layouts[layout_idx]
    return prs.slides.add_slide(layout)


def bg(slide, color=BG):
    """Fill slide background."""
    background = slide.background
    fill = background.fill
    fill.solid()
    fill.fore_color.rgb = color


def box(slide, x, y, w, h, fill=CARD, alpha=None, border=BORDER, border_w=Pt(0.75)):
    """Rounded rectangle card."""
    shape = slide.shapes.add_shape(
        1,  # MSO_SHAPE_TYPE.RECTANGLE
        x, y, w, h
    )
    shape.fill.solid()
    shape.fill.fore_color.rgb = fill
    if border:
        shape.line.color.rgb = border
        shape.line.width = border_w
    else:
        shape.line.fill.background()
    # round corners via XML
    sp = shape.element
    spPr = sp.find(qn('p:spPr'))
    prstGeom = spPr.find(qn('a:prstGeom'))
    if prstGeom is not None:
        prstGeom.set('prst', 'roundRect')
        avLst = prstGeom.find(qn('a:avLst'))
        if avLst is None:
            avLst = etree.SubElement(prstGeom, qn('a:avLst'))
        else:
            avLst.clear()
        gd = etree.SubElement(avLst, qn('a:gd'))
        gd.set('name', 'adj')
        gd.set('fmla', 'val 30000')  # ~corner radius
    return shape


def txt(slide, text, x, y, w, h,
        size=Pt(14), bold=False, color=WHITE,
        align=PP_ALIGN.LEFT, wrap=True, italic=False):
    """Add text box."""
    tf = slide.shapes.add_textbox(x, y, w, h)
    tf.text_frame.word_wrap = wrap
    p = tf.text_frame.paragraphs[0]
    p.alignment = align
    run = p.add_run()
    run.text = text
    run.font.size = size
    run.font.bold = bold
    run.font.color.rgb = color
    run.font.italic = italic
    return tf


def txt_lines(slide, lines, x, y, w, h,
              size=Pt(13), bold=False, color=WHITE,
              align=PP_ALIGN.LEFT, spacing=Pt(6)):
    """Add multi-line text block, each line is (text, color, bold, size)."""
    tf = slide.shapes.add_textbox(x, y, w, h)
    tf.text_frame.word_wrap = True
    first = True
    for item in lines:
        if isinstance(item, str):
            t, c, b, s = item, color, bold, size
        else:
            t = item[0]
            c = item[1] if len(item) > 1 else color
            b = item[2] if len(item) > 2 else bold
            s = item[3] if len(item) > 3 else size
        if first:
            p = tf.text_frame.paragraphs[0]
            first = False
        else:
            p = tf.text_frame.add_paragraph()
        p.alignment = align
        p.space_before = spacing
        run = p.add_run()
        run.text = t
        run.font.size = s
        run.font.bold = b
        run.font.color.rgb = c
    return tf


def gradient_bar(slide, y=0, h=Inches(0.065)):
    """Horizontal gradient bar (cyan → purple → magenta → orange)."""
    bar = slide.shapes.add_shape(1, 0, y, W, h)
    bar.line.fill.background()
    fill = bar.fill
    fill.gradient()
    fill.gradient_angle = 0
    gs = fill.gradient_stops
    gs[0].position = 0.0;  gs[0].color.rgb = CYAN
    gs[1].position = 1.0;  gs[1].color.rgb = MAGENTA
    # add extra stops via XML
    grFill = bar.element.spPr.find(qn('a:gradFill'))
    gsLst  = grFill.find(qn('a:gsLst'))
    def add_gs(pos_pct, r, g, b):
        gs_el = etree.SubElement(gsLst, qn('a:gs'))
        gs_el.set('pos', str(int(pos_pct * 100000)))
        sc = etree.SubElement(gs_el, qn('a:srgbClr'))
        sc.set('val', f'{r:02X}{g:02X}{b:02X}')
    # Clear default 2 stops and rebuild 4
    for el in list(gsLst): gsLst.remove(el)
    add_gs(0.00, 0x00, 0xD4, 0xFF)   # cyan
    add_gs(0.33, 0x8B, 0x5C, 0xF6)   # purple
    add_gs(0.66, 0xFF, 0x00, 0xA0)   # magenta
    add_gs(1.00, 0xFF, 0x6B, 0x35)   # orange


def footer(slide, page, total=12):
    txt(slide,
        f"XURA — XRP-кошелёк и блокчейн-игровая платформа",
        Inches(0.3), H - Inches(0.32), Inches(8), Inches(0.28),
        size=Pt(9), color=LGRAY)
    txt(slide,
        f"{page} / {total}",
        W - Inches(1.2), H - Inches(0.32), Inches(1.0), Inches(0.28),
        size=Pt(9), color=LGRAY, align=PP_ALIGN.RIGHT)


def pic(slide, path, x, y, w, h=None):
    if not os.path.exists(path):
        return None
    if h:
        return slide.shapes.add_picture(path, x, y, w, h)
    return slide.shapes.add_picture(path, x, y, w)


def section_title(slide, text, color=CYAN, y=Inches(0.42)):
    txt(slide, text, Inches(0.55), y, Inches(9), Inches(0.55),
        size=Pt(32), bold=True, color=color)
    # underline via thin line
    line = slide.shapes.add_shape(1, Inches(0.55), y + Inches(0.58),
                                   Inches(2.8), Pt(2))
    line.fill.solid(); line.fill.fore_color.rgb = color
    line.line.fill.background()


def feature_row(slide, title, subtitle, x, y, w, accent=CYAN):
    b = box(slide, x, y, w, Inches(0.72), fill=DGRAY, border=None)
    # accent left bar
    bar = slide.shapes.add_shape(1, x, y, Pt(3), Inches(0.72))
    bar.fill.solid(); bar.fill.fore_color.rgb = accent
    bar.line.fill.background()
    txt(slide, title,   x + Inches(0.18), y + Inches(0.06),
        w - Inches(0.25), Inches(0.28), size=Pt(13), bold=True, color=WHITE)
    txt(slide, subtitle, x + Inches(0.18), y + Inches(0.34),
        w - Inches(0.25), Inches(0.30), size=Pt(10.5), color=LGRAY)


def add_glow(shape, color_hex, radius_pt=20, alpha_pct=65):
    """Add outer glow effect to a shape or picture via XML."""
    sp = shape._element
    spPr = sp.find(qn('p:spPr'))
    if spPr is None:
        return
    effectLst = spPr.find(qn('a:effectLst'))
    if effectLst is None:
        effectLst = etree.SubElement(spPr, qn('a:effectLst'))
    glow_el = etree.SubElement(effectLst, qn('a:glow'))
    glow_el.set('rad', str(int(radius_pt * 12700)))
    clr = etree.SubElement(glow_el, qn('a:srgbClr'))
    clr.set('val', color_hex)
    alpha_el = etree.SubElement(clr, qn('a:alpha'))
    alpha_el.set('val', str(int(alpha_pct * 1000)))


def blur_backdrop(slide, x, y, w, h, color_hex, pad=Inches(0.30), alpha_pct=28):
    """Semi-transparent rounded halo behind a screenshot to simulate blur glow."""
    shape = slide.shapes.add_shape(1, x - pad, y - pad, w + 2*pad, h + 2*pad)
    shape.line.fill.background()
    sp = shape._element
    spPr = sp.find(qn('p:spPr'))
    # round corners
    prstGeom = spPr.find(qn('a:prstGeom'))
    if prstGeom is not None:
        prstGeom.set('prst', 'roundRect')
        avLst = prstGeom.find(qn('a:avLst'))
        if avLst is None:
            avLst = etree.SubElement(prstGeom, qn('a:avLst'))
        else:
            avLst.clear()
        gd = etree.SubElement(avLst, qn('a:gd'))
        gd.set('name', 'adj'); gd.set('fmla', 'val 15000')
    # semi-transparent fill via XML
    for old in spPr.findall(qn('a:solidFill')): spPr.remove(old)
    sf  = etree.SubElement(spPr, qn('a:solidFill'))
    clr = etree.SubElement(sf, qn('a:srgbClr'))
    clr.set('val', color_hex)
    al  = etree.SubElement(clr, qn('a:alpha'))
    al.set('val', str(int(alpha_pct * 1000)))


def table_row(slide, col1, col2, col3, y, row_h=Inches(0.52),
              c1=WHITE, c2=MAGENTA, c3=GREEN, fill=DGRAY, is_header=False,
              total_w=None, col_x=None, col_w=None):
    if total_w is None: total_w = W - Inches(0.9)
    if col_x is None:   col_x = [Inches(0.55), Inches(3.8),  Inches(8.0)]
    if col_w is None:   col_w = [Inches(3.1),  Inches(4.0),  Inches(4.8)]
    bg_fill = CARD if is_header else fill
    b = box(slide, Inches(0.45), y, total_w, row_h,
            fill=bg_fill, border=BORDER if is_header else None,
            border_w=Pt(0.5))
    for i, (t, c) in enumerate([(col1, c1), (col2, c2), (col3, c3)]):
        sz = Pt(11.5) if is_header else Pt(11)
        txt(slide, t, col_x[i], y + Inches(0.12), col_w[i], row_h - Inches(0.1),
            size=sz, bold=is_header, color=c)


# ══════════════════════════════════════════════════════════════════════════════
#  SLIDES
# ══════════════════════════════════════════════════════════════════════════════

def slide_01_title(prs):
    s = new_slide(prs)
    bg(s)
    gradient_bar(s, y=0)
    gradient_bar(s, y=H - Inches(0.065))

    # Logo
    if os.path.exists(LOGO):
        pic(s, LOGO, W/2 - Inches(1.55), Inches(0.55), Inches(3.1))

    # Divider
    div = s.shapes.add_shape(1, W/2 - Inches(3.2), Inches(3.92), Inches(6.4), Pt(2))
    div.fill.gradient()
    div.fill.gradient_angle = 0
    gs = div.fill.gradient_stops
    gs[0].position = 0.0; gs[0].color.rgb = CYAN
    gs[1].position = 1.0; gs[1].color.rgb = MAGENTA
    div.line.fill.background()

    txt(s, "XRP-кошелёк  ·  Блокчейн-игровая платформа",
        Inches(0.5), Inches(4.1), W - Inches(1.0), Inches(0.75),
        size=Pt(30), bold=True, color=CYAN, align=PP_ALIGN.CENTER)

    txt(s, "Некастодиальный  ·  On-chain игры  ·  10 языков  ·  iOS  ·  С 2022 года",
        Inches(0.5), Inches(4.82), W - Inches(1.0), Inches(0.45),
        size=Pt(15), color=LGRAY, align=PP_ALIGN.CENTER)

    # Badge
    badge = box(s, W/2 - Inches(2.5), Inches(5.55), Inches(5.0), Inches(0.50),
                fill=RGBColor(0x05, 0x10, 0x20), border=CYAN, border_w=Pt(0.8))
    txt(s, "v26.7.9  |  Swift · SwiftUI · iOS 26+  ·  Ноль зависимостей",
        W/2 - Inches(2.4), Inches(5.62), Inches(4.8), Inches(0.36),
        size=Pt(11.5), color=CYAN, align=PP_ALIGN.CENTER)

    footer(s, 1)


def slide_02_what(prs):
    s = new_slide(prs)
    bg(s)
    gradient_bar(s)

    section_title(s, "Что такое XURA?", CYAN)

    # Left panel — smaller, text centered
    LP_X = Inches(0.45); LP_W = Inches(4.00); LP_H = Inches(5.60)
    box(s, LP_X, Inches(1.2), LP_W, LP_H, fill=CARD, border=BORDER)
    txt_lines(s, [
        ("XURA — некастодиальный мобильный кошелёк", WHITE, True, Pt(13.5)),
        ("для XRP Ledger в сочетании с", LGRAY, False, Pt(12)),
        ("игровой платформой на блокчейне.", LGRAY, False, Pt(12)),
        ("", LGRAY, False, Pt(7)),
        ("Каждая ставка — реальная XRP-транзакция", LGRAY, False, Pt(12)),
        ("в блокчейне. Выигрыши зачисляются", LGRAY, False, Pt(12)),
        ("напрямую на кошелёк — без заявок,", LGRAY, False, Pt(12)),
        ("скрытых балансов и необходимости доверять.", LGRAY, False, Pt(12)),
        ("", LGRAY, False, Pt(7)),
        ("Кошелёк работает в сети XRPL Mainnet.", LGRAY, False, Pt(12)),
        ("Игровой сервер: работает на XRPL.", LGRAY, False, Pt(12)),
    ], LP_X + Inches(0.15), Inches(1.30), LP_W - Inches(0.30), Inches(5.30),
       size=Pt(12), align=PP_ALIGN.CENTER)

    # Right — 3 feature boxes pulled from right edge
    boxes_data = [
        ("XRPL-кошелёк",      "Некастодиальный · Mainnet · Keychain",              CYAN),
        ("On-chain Казино",    "Слоты · Рулетка · Цвет · Число",                    MAGENTA),
        ("Реферальная система","On-chain регистрация · Бонусы · Розыгрыши",         ORANGE),
    ]
    for i, (title, sub, accent) in enumerate(boxes_data):
        feature_row(s, title, sub, Inches(4.65), Inches(1.2) + i * Inches(1.25),
                    Inches(5.00), accent)

    # Screenshot — explicit height, pulled away from right edge
    sp = os.path.join(SHOTS, "10_main_wallet.png")
    if os.path.exists(sp):
        pic(s, sp, Inches(9.90), Inches(1.2), Inches(2.25), Inches(4.88))

    footer(s, 2)


def slide_03_why(prs):
    s = new_slide(prs)
    bg(s)
    gradient_bar(s)

    section_title(s, "Почему XURA?", MAGENTA)

    rows = [
        ("Параметр",          "Традиционное казино",           "XURA ✓",                       LGRAY,   MAGENTA, CYAN,   True),
        ("Хранение средств",  "Платформа держит ваши средства","Пользователь — некастодиально", WHITE,   MAGENTA, GREEN,  False),
        ("Депозиты",          "Внутренний баланс (off-chain)", "Прямая транзакция XRPL",        WHITE,   MAGENTA, GREEN,  False),
        ("Вывод средств",     "Заявка, могут заморозить",      "Не нужен — всё on-chain",       WHITE,   MAGENTA, GREEN,  False),
        ("Прозрачность",      "Непрозрачный RNG",              "Каждая ставка проверяема",      WHITE,   MAGENTA, GREEN,  False),
        ("Приватный ключ",    "Не применимо",                  "Никогда не покидает устройство",WHITE,   MAGENTA, GREEN,  False),
        ("Риск потери средств","Банкротство платформы",        "Ноль — всегда на XRPL",         WHITE,   MAGENTA, GREEN,  False),
    ]
    # Narrowed rows: total_w=8.80", col layout re-proportioned
    ROW_W   = Inches(8.80)
    R_COL_X = [Inches(0.55), Inches(3.05), Inches(5.90)]
    R_COL_W = [Inches(2.30), Inches(2.65), Inches(2.90)]
    for i, (c1, c2, c3, col1, col2, col3, hdr) in enumerate(rows):
        ry = Inches(1.3) + i * Inches(0.64)
        fill = CARD if (i % 2 == 0 and not hdr) else DGRAY
        table_row(s, c1, c2, c3, ry, Inches(0.57), col1, col2, col3,
                  fill=fill, is_header=hdr,
                  total_w=ROW_W, col_x=R_COL_X, col_w=R_COL_W)

    # Green block — full-height right of table (x=9.45", rows span y=1.30"→5.78")
    GX = Inches(9.45); GY = Inches(1.28); GW = Inches(3.45); GH = Inches(4.60)
    mini = box(s, GX, GY, GW, GH, fill=RGBColor(0x02, 0x12, 0x08),
               border=GREEN, border_w=Pt(1.2))
    # Header
    txt(s, "XURA МИНИ-ЭКОСИСТЕМА", GX + Inches(0.15), GY + Inches(0.14),
        GW - Inches(0.30), Inches(0.30), size=Pt(11), bold=True, color=GREEN,
        align=PP_ALIGN.CENTER)
    # Divider line
    div = s.shapes.add_shape(1, GX + Inches(0.20), GY + Inches(0.52),
                             GW - Inches(0.40), Pt(1))
    div.fill.solid(); div.fill.fore_color.rgb = GREEN; div.line.fill.background()
    # Three sections
    sections = [
        ("XRPL-кошелёк",        "Некастодиальный · AES-256-GCM\nFace ID · Автоблокировка · PBKDF2", CYAN),
        ("On-Chain Казино",      "Слоты · Рулетка\nУгадай цвет · Угадай число",                      GOLD),
        ("Реферальная платформа","Пассивный доход от приглашённых\nигроков · выплаты on-chain",       MAGENTA),
    ]
    sy = GY + Inches(0.65)
    for title, sub, accent in sections:
        txt(s, f"▸  {title}", GX + Inches(0.18), sy,
            GW - Inches(0.30), Inches(0.28), size=Pt(11), bold=True, color=accent)
        txt(s, sub, GX + Inches(0.30), sy + Inches(0.28),
            GW - Inches(0.40), Inches(0.36), size=Pt(9.5), color=LGRAY)
        sy += Inches(0.78)
    # Footer line
    div2 = s.shapes.add_shape(1, GX + Inches(0.20), GY + GH - Inches(0.52),
                              GW - Inches(0.40), Pt(1))
    div2.fill.solid(); div2.fill.fore_color.rgb = GREEN; div2.line.fill.background()
    txt(s, "На основе XRPL · Ноль внешних зависимостей",
        GX + Inches(0.10), GY + GH - Inches(0.44),
        GW - Inches(0.20), Inches(0.32), size=Pt(9), color=GREEN,
        align=PP_ALIGN.CENTER)

    footer(s, 3)


def slide_04_vision(prs):
    s = new_slide(prs)
    bg(s)
    gradient_bar(s)

    section_title(s, "Видение: Будущее on-chain гейминга", PURPLE)

    # Hero card
    hero = box(s, Inches(0.45), Inches(1.3), W - Inches(0.9), Inches(0.95),
               fill=CARD, border=BORDER)
    txt(s, "XURA — это proof-of-concept, а не просто продукт.",
        Inches(0.6), Inches(1.35), W - Inches(1.2), Inches(0.42),
        size=Pt(17), bold=True, color=WHITE, align=PP_ALIGN.CENTER)
    txt(s, "Эталонная реализация того, как должен работать on-chain гейминг — прозрачный, некастодиальный, проверяемый каждым.",
        Inches(0.6), Inches(1.72), W - Inches(1.2), Inches(0.44),
        size=Pt(12), color=LGRAY, align=PP_ALIGN.CENTER)

    # 5 chain boxes
    chains = [
        ("Ethereum",  "EVM · смарт-контракты",    CYAN,    0.00),
        ("Solana",    "SOL · SPL токены",           PURPLE,  0.22),
        ("XRPL ★",   "Эталонная реализация",       CYAN,    0.44),
        ("TON",       "Экосистема Telegram",         MAGENTA, 0.66),
        ("Stellar",   "XLM · схожая арх.",          ORANGE,  0.88),
    ]
    chain_w = Inches(2.35)
    gap = (W - Inches(0.9) - 5 * chain_w) / 4
    for i, (name, sub, accent, _) in enumerate(chains):
        cx = Inches(0.45) + i * (chain_w + gap)
        cy = Inches(2.52)
        is_xrpl = name.startswith("XRPL")
        fill_c = RGBColor(0x02, 0x18, 0x28) if is_xrpl else CARD
        b = box(s, cx, cy, chain_w, Inches(0.90), fill=fill_c, border=accent, border_w=Pt(1.5 if is_xrpl else 0.75))
        txt(s, name, cx, cy + Inches(0.1), chain_w, Inches(0.38),
            size=Pt(15), bold=True, color=accent, align=PP_ALIGN.CENTER)
        txt(s, sub,  cx, cy + Inches(0.47), chain_w, Inches(0.32),
            size=Pt(10), color=LGRAY, align=PP_ALIGN.CENTER)

    # 3 principle boxes
    principles = [
        ("Без аккаунта казино",      "Вы всегда контролируете средства.\nБез депозита. Без заявок на вывод.",    CYAN),
        ("Каждая ставка = транзакция","Ставки — нативные транзакции блокчейна\nс проверяемыми мемо-полями.",     MAGENTA),
        ("Сервер не мошенничает",    "Каждый исход подписан. Результаты\nпроверяемы on-chain каждым.",           GREEN),
    ]
    pw = Inches(4.0)
    pg = (W - Inches(0.9) - 3 * pw) / 2
    for i, (title, sub, accent) in enumerate(principles):
        px = Inches(0.45) + i * (pw + pg)
        py = Inches(3.72)
        b = box(s, px, py, pw, Inches(1.55), fill=CARD, border=accent, border_w=Pt(1.0))
        # accent bottom line — below the card
        bl = s.shapes.add_shape(1, px, py + Inches(1.55) + Pt(5), pw, Pt(3))
        bl.fill.solid(); bl.fill.fore_color.rgb = accent; bl.line.fill.background()
        txt(s, title, px + Inches(0.15), py + Inches(0.18), pw - Inches(0.3), Inches(0.38),
            size=Pt(14), bold=True, color=accent, align=PP_ALIGN.CENTER)
        txt(s, sub, px + Inches(0.1), py + Inches(0.58), pw - Inches(0.2), Inches(0.85),
            size=Pt(11), color=LGRAY, align=PP_ALIGN.CENTER)

    footer(s, 4)


def slide_05_wallet(prs):
    s = new_slide(prs)
    bg(s)
    gradient_bar(s)

    section_title(s, "Функции кошелька", CYAN)

    features = [
        ("Создать кошелёк",      "Новая пара ключей XRPL — seed показывается один раз, шифруется в iOS Keychain AES-256-GCM"),
        ("Восстановить кошелёк", "Импорт любого XRPL-аккаунта через sEd… seed-фразу"),
        ("Отправить XRP",        "Ввод вручную или QR-скан · тег назначения · подтверждение паролем"),
        ("Получить XRP",         "Ваш адрес в виде QR-кода + копирование одним нажатием"),
        ("История транзакций",   "Список в реальном времени через WebSocket · нажмите для подробностей"),
        ("Баланс онлайн",        "Постоянный WebSocket-актор к wss://xrplcluster.com"),
        ("Режим Testnet",        "Переключение на XRPL Altnet для разработки без реальных средств"),
    ]
    accents = [CYAN, CYAN, PURPLE, PURPLE, GOLD, GOLD, ORANGE]
    for i, ((title, sub), accent) in enumerate(zip(features, accents)):
        feature_row(s, title, sub, Inches(0.45), Inches(1.32) + i * Inches(0.78),
                    Inches(5.80), accent)

    # Screenshots — right zone 6.50"→13.0", bigger now that tiles are shorter
    SW = Inches(1.85); SH = Inches(4.01); SY = Inches(1.32)
    screens = ["10_main_wallet.png", "11_send_payment.png", "12_receive_payment_qr.png"]
    for i, fn in enumerate(screens):
        sp = os.path.join(SHOTS, fn)
        if os.path.exists(sp):
            pic(s, sp, Inches(6.65) + i * (SW + Inches(0.25)), SY, SW, SH)

    footer(s, 5)


def slide_06_security(prs):
    s = new_slide(prs)
    bg(s)
    gradient_bar(s)

    section_title(s, "Безопасность", PURPLE)

    features = [
        ("iOS Keychain  AES-256-GCM",
         "Seed зашифрован через CryptoKit.AES.GCM — ключ в Keychain, никогда в открытом виде", PURPLE),
        ("Face ID / Touch ID",
         "Биометрическая разблокировка через LocalAuthentication (нативный iOS)", CYAN),
        ("Пароль приложения (PBKDF2)",
         "Опциональный PIN — PBKDF2-HMAC-SHA1 через CommonCrypto, не хранится в открытом виде", MAGENTA),
        ("Автоблокировка по бездействию",
         "Экран блокируется после настраиваемого периода бездействия (InactivityGuard)", GOLD),
        ("Обнаружение джейлбрейка",
         "Проверяет Cydia, подозрительные пути файловой системы, доступные для записи директории", ORANGE),
        ("Без сторонних зависимостей",
         "Ноль внешних библиотек — только CryptoKit, Security, LocalAuthentication, URLSession", GREEN),
    ]
    for i, (title, sub, accent) in enumerate(features):
        feature_row(s, title, sub, Inches(0.45), Inches(1.35) + i * Inches(0.82), Inches(7.8), accent)

    # Hero card — centered above screenshots (SS_X0=8.55, total_w=3.55, center=10.325")
    HX = Inches(9.05); HW = Inches(2.55); HH = Inches(1.10); HY = Inches(1.42)
    hero = box(s, HX, HY, HW, HH,
               fill=RGBColor(0x0A, 0x06, 0x24), border=PURPLE, border_w=Pt(1.5))
    # Face ID icon
    fi = box(s, HX + (HW - Inches(0.46)) // 2, HY + Inches(0.10),
             Inches(0.46), Inches(0.46), fill=PURPLE, border=None)
    txt(s, "󰯊", HX + (HW - Inches(0.46)) // 2, HY + Inches(0.12),
        Inches(0.46), Inches(0.40), size=Pt(16), color=WHITE, align=PP_ALIGN.CENTER)
    txt(s, "Ваши ключи. Ваши монеты.", HX + Inches(0.05), HY + Inches(0.60),
        HW - Inches(0.10), Inches(0.26), size=Pt(11.5), bold=True, color=WHITE,
        align=PP_ALIGN.CENTER)
    txt(s, "Seed никогда не уходит на сервер", HX + Inches(0.05), HY + Inches(0.84),
        HW - Inches(0.10), Inches(0.22), size=Pt(9.5), color=LGRAY,
        align=PP_ALIGN.CENTER)

    # Screenshots — centered in right column (8.70"→13.33"), explicit height
    SS_W = Inches(1.65); SS_H = Inches(3.58); SS_Y = Inches(2.70)
    SS_X0 = Inches(8.55)   # closer to left column (ends 8.25"), center=10.325"
    screens = ["05_set_password.png", "09_enter_password.png"]
    for i, fn in enumerate(screens):
        sp = os.path.join(SHOTS, fn)
        if os.path.exists(sp):
            pic(s, sp, SS_X0 + i * (SS_W + Inches(0.25)), SS_Y, SS_W, SS_H)

    footer(s, 6)


def slide_07_games(prs):
    s = new_slide(prs)
    bg(s)
    gradient_bar(s)

    section_title(s, "Игры", ORANGE)

    txt(s, "Каждая ставка = реальная транзакция XRPL  ·  Сервер отвечает подписанным платежом  ·  Результат проверяем on-chain",
        Inches(0.5), Inches(1.05), W - Inches(1.0), Inches(0.28),
        size=Pt(11), color=LGRAY)

    games = [
        ("Игровой автомат",    "3×3 барабана · 5 линий\n7 символов: XRP→RKT→MOON\nDIA→WHAL→JKPT→WILD", "×2 – ×100",  GOLD,    "15_slot_game.png"),
        ("Угадай цвет",        "Выберите красный или чёрный",                                             "×2 выплата", MAGENTA, "16_color_game.png"),
        ("Угадай число",       "Выберите число 1–36",                                                     "×36 выплата",ORANGE,  "17_number_game.png"),
        ("Европ. рулетка",     "Полный стол: число,\nкрасн./чёрн., дюжины,\nчётн./нечётн., колонки",    "×2 – ×36",   GOLD,    "18_roulette_game.png"),
    ]
    gw = Inches(3.0)
    gx0 = Inches(0.45)
    for i, (name, desc, payout, accent, fn) in enumerate(games):
        gx = gx0 + i * (gw + Inches(0.15))
        gy = Inches(1.5)
        gh = Inches(5.6)
        b = box(s, gx, gy, gw, gh, fill=CARD, border=accent, border_w=Pt(1.3))
        txt(s, name, gx, gy + Inches(0.12), gw, Inches(0.40),
            size=Pt(14.5), bold=True, color=accent, align=PP_ALIGN.CENTER)
        # payout badge — centered in gap between name (ends gy+0.52") and desc (starts gy+1.0")
        pb = box(s, gx + gw/2 - Inches(0.85), gy + Inches(0.57),
                 Inches(1.7), Inches(0.38), fill=accent, border=None)
        pf = txt(s, payout, gx + gw/2 - Inches(0.85), gy + Inches(0.57),
            Inches(1.7), Inches(0.38), size=Pt(13), bold=True,
            color=BLACK, align=PP_ALIGN.CENTER)
        pf.text_frame._txBody.find(qn('a:bodyPr')).set('anchor', 'ctr')
        txt(s, desc, gx + Inches(0.1), gy + Inches(1.0),
            gw - Inches(0.2), Inches(0.85), size=Pt(10.5), color=LGRAY,
            align=PP_ALIGN.CENTER)
        # screenshot — explicit size so it stays inside card (card bottom = gy+gh = 7.10")
        # img starts at gy+1.90=3.40", height 3.45" → ends at 6.85" ✓
        img_w = Inches(1.60)
        img_h = Inches(3.45)
        img_x = gx + (gw - img_w) // 2
        sp = os.path.join(SHOTS, fn)
        if os.path.exists(sp):
            pic(s, sp, img_x, gy + Inches(1.90), img_w, img_h)

    footer(s, 7)


def slide_08_screenshots(prs):
    s = new_slide(prs)
    bg(s)
    gradient_bar(s)

    section_title(s, "Скриншоты приложения", CYAN)

    # Top row — 5 screenshots
    # sw=1.62", sh=3.50" → ends at 1.25+3.50=4.75"
    # step = (W - 0.90 - 5*1.62) / 4 gaps, computed as int
    top_screens = [
        ("01_onboarding_1.png",        "Онбординг"),
        ("10_main_wallet.png",         "Кошелёк"),
        ("11_send_payment.png",        "Отправка XRP"),
        ("13_transaction_history.png", "История"),
        ("14_select_game.png",         "Выбор игры"),
    ]
    SW  = Inches(1.62)
    SH  = Inches(3.50)    # explicit height — screenshots stay within top row
    SY  = Inches(1.22)
    # integer step to avoid float drift
    _total_gap = W - Inches(0.90) - 5 * SW
    _step = SW + _total_gap // 4

    for i, (fn, label) in enumerate(top_screens):
        sx = Inches(0.45) + i * _step
        txt(s, label, sx, Inches(1.00), SW, Inches(0.26),
            size=Pt(10), color=LGRAY, align=PP_ALIGN.CENTER)
        sp_path = os.path.join(SHOTS, fn)
        if os.path.exists(sp_path):
            pic(s, sp_path, sx, SY, SW, SH)

    # Bottom row — cards with mini screenshot + label
    # sy=5.10", card h=2.00" → ends at 7.10" (footer 7.18" ✓)
    bottom = [
        ("15_slot_game.png",    "Автомат",  GOLD),
        ("18_roulette_game.png","Рулетка",  GOLD),
        ("19_win_screen.png",   "ВЫИГРЫШ",  GREEN),
        ("20_lost_screen.png",  "ПРОИГРЫШ", MAGENTA),
        ("30_roulette_wheel.png","Колесо",  ORANGE),
    ]
    BSY = Inches(5.10)
    BCH = Inches(2.00)    # card height → ends at 7.10" ✓
    MSW = Inches(0.72)    # mini screenshot width
    MSH = Inches(1.40)    # height: BSY+LBH+PAD+0.06+1.40 = 7.06" < card end 7.10" ✓
    LBH = Inches(0.32)    # label row height at top
    PAD = Inches(0.08)    # inner padding

    for i, (fn, label, accent) in enumerate(bottom):
        sx = Inches(0.45) + i * _step
        # card background
        box(s, sx, BSY, SW, BCH, fill=CARD, border=accent, border_w=Pt(0.75))
        # label at top, centered
        txt(s, label,
            sx, BSY + PAD, SW, LBH,
            size=Pt(11.5), bold=True, color=accent, align=PP_ALIGN.CENTER)
        # screenshot centered horizontally below label
        img_x = sx + (SW - MSW) // 2
        img_y = BSY + LBH + PAD + Inches(0.06)
        sp_path = os.path.join(SHOTS, fn)
        if os.path.exists(sp_path):
            pic(s, sp_path, img_x, img_y, MSW, MSH)

    footer(s, 8)


def slide_09_referral(prs):
    s = new_slide(prs)
    bg(s)
    gradient_bar(s)

    section_title(s, "Реферальная система", CYAN)

    steps = [
        ("1", "Регистрация on-chain",
         "Оплатите 66 XRP → навсегда записывается в XRP Ledger.\nРеферальный статус нельзя отменить.", CYAN),
        ("2", "Поделитесь кодом",
         "Приглашайте пользователей — количество приглашённых не ограничено.\nЧисло реферальных позиций ограничено.", GOLD),
        ("3", "Зарабатывайте вместе",
         "Вы и ваши рефералы получают бонусные жизни за ставку.\nУчаствуйте в ежедневном розыгрыше.", MAGENTA),
        ("4", "Восстановите в любой момент",
         "Потеряли код? Восстановите за 13 XRP.\nВсё on-chain — прозрачно и проверяемо.", ORANGE),
    ]
    # Left cards — shorter height + smaller step
    for i, (num, title, sub, accent) in enumerate(steps):
        ry = Inches(1.28) + i * Inches(1.05)
        b = box(s, Inches(0.45), ry, Inches(6.3), Inches(0.90), fill=CARD, border=None)
        circ = s.shapes.add_shape(9, Inches(0.55), ry + Inches(0.12),
                                   Inches(0.65), Inches(0.65))
        circ.fill.solid(); circ.fill.fore_color.rgb = accent
        circ.line.fill.background()
        num_tf = txt(s, num, Inches(0.55), ry + Inches(0.12), Inches(0.65), Inches(0.65),
                     size=Pt(16), bold=True, color=BLACK, align=PP_ALIGN.CENTER)
        num_tf.text_frame._txBody.find(qn('a:bodyPr')).set('anchor', 'ctr')
        txt(s, title, Inches(1.35), ry + Inches(0.06),
            Inches(5.2), Inches(0.32), size=Pt(13), bold=True, color=accent)
        txt(s, sub, Inches(1.35), ry + Inches(0.38),
            Inches(5.2), Inches(0.46), size=Pt(10.5), color=LGRAY)

    # Layout right side:
    # Screenshots: x=7.20 (w=1.30) and x=8.65 (w=1.30) → end at 9.95"
    # Fee block:   x=10.15, w=2.90 → end at 13.05" (margin 0.28")
    SS_w  = Inches(1.30)
    SS_h  = Inches(2.82)   # portrait ~9:19.5
    SS_y  = Inches(1.28)
    ref_screens = [
        ("23_referral.png",        '00D4FF'),   # cyan blur
        ("24_become_referral.png", '8B5CF6'),   # purple blur
    ]
    for i, (fn, glow_hex) in enumerate(ref_screens):
        sx = Inches(7.20) + i * Inches(1.45)
        sp_path = os.path.join(SHOTS, fn)
        if os.path.exists(sp_path):
            pic(s, sp_path, sx, SS_y, SS_w, SS_h)

    # Fee table — to the RIGHT of screenshots, compact
    FT_x = Inches(10.15);  FT_w = Inches(2.55)   # ends 12.70" (margin 0.63")
    FT_y = Inches(1.28);   FT_h = Inches(2.82)   # same height as screenshots
    box(s, FT_x, FT_y, FT_w, FT_h,
        fill=RGBColor(0x03, 0x14, 0x0A), border=GREEN, border_w=Pt(1.0))
    txt(s, "Структура сборов", FT_x, FT_y + Inches(0.14), FT_w, Inches(0.34),
        size=Pt(12), bold=True, color=GREEN, align=PP_ALIGN.CENTER)

    fee_rows = [
        ("Регистрационный сбор", "66 XRP",       GREEN),
        ("Восстановление кода",  "13 XRP",        GREEN),
        ("Отмена",               "Невозможна",    MAGENTA),
        ("Реферальных мест",     "Ограничено",    ORANGE),
        ("Приглашённых",         "∞",             CYAN),
    ]
    for i, (label, val, vc) in enumerate(fee_rows):
        ry2 = FT_y + Inches(0.60) + i * Inches(0.38)
        txt(s, label, FT_x + Inches(0.16), ry2, Inches(1.55), Inches(0.30),
            size=Pt(10.5), color=LGRAY)
        txt(s, val, FT_x + Inches(0.16), ry2, FT_w - Inches(0.32), Inches(0.30),
            size=Pt(10.5), bold=True, color=vc, align=PP_ALIGN.RIGHT)

    footer(s, 9)


def slide_10_arch(prs):
    s = new_slide(prs)
    bg(s)
    gradient_bar(s)

    section_title(s, "Архитектура и стек", CYAN)

    # Left column:  0.45" → 6.90"  (width 6.45")
    # Gap:          6.90" → 7.30"  (0.40" clearance)
    # Right column: 7.30" → 12.85" (width 5.55", margin 0.48")
    L_x0 = Inches(0.45);  L_w0 = Inches(6.45)
    R_x0 = Inches(7.30);  R_w0 = Inches(5.55)

    # Left — 6 layers, fixed step
    layers = [
        ("Слой представления (SwiftUI)", "NavigationStack · @Observable · 30+ экранов",              CYAN),
        ("AppCoordinator",               "@Observable маршрутизация · push/pop/sheet",                PURPLE),
        ("Сетевой слой",                 "XrplWebSocket (actor) · XrplClient · URLSession",           GOLD),
        ("Слой безопасности",            "KeychainHelper · SeedStorage · PasswordCipher · BiometricManager", MAGENTA),
        ("Игровой слой",                 "GameCalculator · SlotReelStrip · RouletteWheelSpinner",     ORANGE),
        ("Криптография (Swift)",         "XRPWallet · ed25519 · Base58 · RIPEMD160 — ноль зависимостей", GREEN),
    ]
    for i, (title, sub, accent) in enumerate(layers):
        feature_row(s, title, sub, L_x0, Inches(1.35) + i * Inches(0.82), L_w0, accent)

    # Right — 7 tech tags, fixed step
    tech = [
        ("CryptoKit",           "Шифрование seed AES-256-GCM",  PURPLE),
        ("CommonCrypto",        "Хеш пароля PBKDF2",             MAGENTA),
        ("Security.framework",  "Чтение/запись Keychain",        CYAN),
        ("LocalAuthentication", "Face ID / Touch ID",            CYAN),
        ("AVFoundation",        "Воспроизведение звука",         GOLD),
        ("CoreHaptics",         "Расширенные вибрации",          ORANGE),
        ("URLSession",          "WebSocket + REST XRPL RPC",     GREEN),
    ]
    for i, (name, sub, accent) in enumerate(tech):
        ty = Inches(1.35) + i * Inches(0.68)
        box(s, R_x0, ty, R_w0, Inches(0.60), fill=DGRAY, border=None)
        bar = s.shapes.add_shape(1, R_x0, ty, Pt(3), Inches(0.60))
        bar.fill.solid(); bar.fill.fore_color.rgb = accent; bar.line.fill.background()
        txt(s, name, R_x0 + Inches(0.15), ty + Inches(0.04),
            Inches(2.1), Inches(0.28), size=Pt(12), bold=True, color=accent)
        txt(s, sub, R_x0 + Inches(2.35), ty + Inches(0.16),
            R_w0 - Inches(2.50), Inches(0.28), size=Pt(10.5), color=LGRAY)

    # Badge
    badge_y = H - Inches(1.05)
    badge = box(s, Inches(0.45), badge_y, W - Inches(0.9), Inches(0.55),
                fill=RGBColor(0x03, 0x14, 0x0A), border=GREEN)
    txt(s, "✓ Swift 5 · SwiftUI · @Observable · iOS 26+  ·  Ноль внешних зависимостей  ·  Только Apple frameworks",
        Inches(0.6), badge_y + Inches(0.07), W - Inches(1.2), Inches(0.42),
        size=Pt(12.5), bold=True, color=GREEN, align=PP_ALIGN.CENTER)

    footer(s, 10)


def slide_11_roadmap(prs):
    s = new_slide(prs)
    bg(s)
    gradient_bar(s)

    section_title(s, "Дорожная карта", GREEN)

    # ── Layout (all explicit Inches, no division) ───────────────────────────
    # Panels
    L_x = Inches(0.50);  L_w = Inches(5.90)   # left  0.50 → 6.40"
    R_x = Inches(6.65);  R_w = Inches(6.18)   # right 6.65 → 12.83"
    PH  = Inches(5.60);  PY  = Inches(1.30)

    # Left inner content — shifted right, narrower
    LI_x = Inches(1.10);  LI_w = Inches(4.90)  # 1.10 → 6.00" (inside 6.40") ✓

    # Right header
    RH_x = Inches(7.30);  RH_w = Inches(5.10)  # 7.30 → 12.40" (inside 12.83") ✓

    # Right cards (inner boxes) — shifted right, shorter than header
    RC_x = Inches(7.40);  RC_w = Inches(4.90)  # 7.40 → 12.30" (inside 12.83") ✓
    RT_x = RC_x + Inches(0.14)                 # card text x
    RT_w = RC_w - Inches(0.28)                 # card text w → ends at 12.16" ✓

    # Left — Completed
    box(s, L_x, PY, L_w, PH, fill=CARD, border=GREEN, border_w=Pt(0.75))
    txt(s, "✓  Выполнено", L_x, Inches(1.38), L_w, Inches(0.38),
        size=Pt(14), bold=True, color=GREEN, align=PP_ALIGN.CENTER)
    ul_len = Inches(1.8)
    ul_lx  = L_x + (L_w - ul_len) // 2
    ul = s.shapes.add_shape(1, ul_lx, Inches(1.76), ul_len, Pt(1.5))
    ul.fill.solid(); ul.fill.fore_color.rgb = GREEN; ul.line.fill.background()

    done_items = [
        "Некастодиальный XRP-кошелёк — Mainnet готов",
        "Face ID / Touch ID + пароль PBKDF2",
        "QR отправка/получение (сканер AVFoundation)",
        "История транзакций в реальном времени (WebSocket)",
        "UI Европейской рулетки + протокол",
        "Угадай цвет / Угадай число — UI + протокол",
        "Игровой автомат — 3×3 · 5 линий · 7 символов",
        "Реферальная система — on-chain",
        "Локализация на 10 языков",
        "Вибрация (CoreHaptics)",
    ]
    for i, item in enumerate(done_items):
        txt(s, f"✓  {item}", LI_x, Inches(1.90) + i * Inches(0.43),
            LI_w, Inches(0.38), size=Pt(11), color=LGRAY)

    # Right — Coming Soon
    box(s, R_x, PY, R_w, PH, fill=CARD, border=CYAN, border_w=Pt(0.75))
    txt(s, "▶  В разработке", R_x, Inches(1.38), R_w, Inches(0.38),
        size=Pt(14), bold=True, color=CYAN, align=PP_ALIGN.CENTER)
    ul2_len = Inches(2.0)
    ul2_x   = R_x + (R_w - ul2_len) // 2
    ul2 = s.shapes.add_shape(1, ul2_x, Inches(1.76), ul2_len, Pt(1.5))
    ul2.fill.solid(); ul2.fill.fore_color.rgb = CYAN; ul2.line.fill.background()

    soon_items = [
        ("Запуск игрового сервера", "Срок: ближайшие недели",              CYAN),
        ("Релиз в App Store",       "Дистрибуция iOS",                     CYAN),
        ("Push-уведомления",        "Входящие платежи",                    PURPLE),
        ("Совместимость с Android", "Единый протокол ed25519 и seed-фразы",GOLD),
        ("Мультичейн расширение",   "ETH · SOL · Stellar · TON",           MAGENTA),
    ]
    for i, (title, sub, accent) in enumerate(soon_items):
        iy = Inches(1.90) + i * Inches(0.90)
        box(s, RC_x, iy, RC_w, Inches(0.75),
            fill=DGRAY, border=accent, border_w=Pt(0.75))
        txt(s, f"→  {title}", RT_x, iy + Inches(0.06), RT_w, Inches(0.34),
            size=Pt(12.5), bold=True, color=accent)
        txt(s, sub,            RT_x, iy + Inches(0.38), RT_w, Inches(0.28),
            size=Pt(10.5), color=LGRAY)

    footer(s, 11)


def slide_12_contacts(prs):
    s = new_slide(prs)
    bg(s)
    gradient_bar(s, y=0)
    gradient_bar(s, y=H - Inches(0.065))

    if os.path.exists(LOGO):
        pic(s, LOGO, W/2 - Inches(1.05), Inches(0.55), Inches(2.1))

    txt(s, "Создано с ♥ на XRP Ledger  ·  С 2022 года",
        Inches(0.5), Inches(3.25), W - Inches(1.0), Inches(0.45),
        size=Pt(16), color=CYAN, align=PP_ALIGN.CENTER)

    # Contact boxes
    contacts = [
        ("GitHub",  "SamuilOlegovich",           PURPLE),
        ("Email",   "samuilolegovich@gmail.com",  MAGENTA),
    ]
    total_w = Inches(3.1) * 2 + Inches(0.5)
    cx0 = W/2 - total_w/2
    for i, (label, val, accent) in enumerate(contacts):
        cx = cx0 + i * (Inches(3.1) + Inches(0.5))
        b = box(s, cx, Inches(3.85), Inches(3.1), Inches(0.95),
                fill=CARD, border=accent, border_w=Pt(1.2))
        txt(s, label, cx, Inches(3.92), Inches(3.1), Inches(0.32),
            size=Pt(10.5), bold=True, color=accent, align=PP_ALIGN.CENTER)
        txt(s, val, cx, Inches(4.2), Inches(3.1), Inches(0.52),
            size=Pt(13), color=WHITE, align=PP_ALIGN.CENTER)

    # Disclaimer
    disc = box(s, Inches(0.6), Inches(5.25), W - Inches(1.2), Inches(1.4),
               fill=RGBColor(0x14, 0x06, 0x00), border=ORANGE, border_w=Pt(1.0))
    txt(s, "Отказ от ответственности:", Inches(0.8), Inches(5.35), W - Inches(1.5), Inches(0.32),
        size=Pt(11.5), bold=True, color=ORANGE)
    txt(s,
        "XURA не предоставляет финансовые или инвестиционные консультации. Криптовалюты волатильны, "
        "и все транзакции в XRP Ledger необратимы. Пользователи несут полную ответственность за "
        "соблюдение местного законодательства в отношении криптовалют и онлайн-игр.",
        Inches(0.8), Inches(5.67), W - Inches(1.5), Inches(0.85),
        size=Pt(10), color=LGRAY)

    txt(s,
        "Бесплатно для некоммерческого использования как кошелёк  ·  Игровой сервер является проприетарным  ·  Коммерческие запросы приветствуются",
        Inches(0.5), H - Inches(0.88), W - Inches(1.0), Inches(0.28),
        size=Pt(10), color=LGRAY, align=PP_ALIGN.CENTER)

    footer(s, 12)


# ══════════════════════════════════════════════════════════════════════════════
#  MAIN
# ══════════════════════════════════════════════════════════════════════════════

def main():
    prs = Presentation()
    prs.slide_width  = W
    prs.slide_height = H

    slide_01_title(prs)
    slide_02_what(prs)
    slide_03_why(prs)
    slide_04_vision(prs)
    slide_05_wallet(prs)
    slide_06_security(prs)
    slide_07_games(prs)
    slide_08_screenshots(prs)
    slide_09_referral(prs)
    slide_10_arch(prs)
    slide_11_roadmap(prs)
    slide_12_contacts(prs)

    prs.save(OUT)
    print(f"✓ Saved: {OUT}")
    print(f"  Slides: {len(prs.slides)}")


if __name__ == "__main__":
    main()
