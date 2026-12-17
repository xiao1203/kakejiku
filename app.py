"""毛筆フォントで縦書き文字画像（透過PNG）を作る Streamlit アプリ。"""

import io
import json
import os
import re
import unicodedata

import streamlit as st
from PIL import Image, ImageChops, ImageDraw, ImageFont

# ===== 設定 =====
COLORS = {
    "黒（墨）": "#1a1a1a",
    "朱": "#c8322b",
}
CHAR_SIZE = 400          # 1文字あたりの文字サイズ(px)
CHAR_PITCH = 1.05        # 字の送り（文字サイズに対する比率）
MARGIN = 0.12            # 切り抜き時の余白（文字サイズに対する比率）
SMALL_KANA_RIGHT = 0.40  # 小書き仮名の右端の位置（字の中心からの距離、文字サイズ比）
SMALL_KANA_TOP = 0.08    # 小書き仮名の上端の位置（字の枠の上端からの距離、文字サイズ比）
MAX_CHARS = 5

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
FONTS_JSON = os.path.join(BASE_DIR, "fonts.json")
FONT_DIR = os.environ.get("FONT_DIR", os.path.join(BASE_DIR, "fonts"))

ROTATE_CHARS = set("ー〜～")
FALLBACK = {"〜": "～~", "～": "〜~"}  # フォントに無いときに代わりに使う字
SMALL_KANA = set("ぁぃぅぇぉっゃゅょゎゕゖァィゥェォッャュョヮヵヶ")
ALLOWED = re.compile(r"^[\u3041-\u3096\u30A1-\u30FA\u30FC\u3005\u301C\uFF5E\u3400-\u4DBF\u4E00-\u9FFF\uF900-\uFAFF]+$")


# ===== フォント =====
def load_font_list():
    """fonts.json のうち、実際にファイルがあるものだけを返す {表示名: パス}。
    url の行はダウンロード済みの fonts/ を、file の行はアプリからの相対パスを見る。"""
    with open(FONTS_JSON, encoding="utf-8") as f:
        entries = json.load(f)
    fonts = {}
    for e in entries:
        if "file" in e:
            path = os.path.join(BASE_DIR, unicodedata.normalize("NFC", e["file"]))
        else:
            path = os.path.join(FONT_DIR, os.path.basename(e["url"]))
        if os.path.exists(path):
            fonts[e["name"]] = path
    return fonts


@st.cache_resource
def get_font(path):
    return ImageFont.truetype(path, CHAR_SIZE)


# ===== 描画 =====
def has_glyph(font, ch):
    """フォントにその字があるか。
    無い字は私用領域の字と同じ豆腐になるか、何も描かれない（収録字の少ないフォント）ことで判定。"""
    mask = font.getmask(ch)
    return mask.getbbox() is not None and bytes(mask) != bytes(font.getmask("\ue000"))


def resolve_char(font, ch):
    """描ける字を返す。代わりの字も無ければ None。"""
    for c in ch + FALLBACK.get(ch, ""):
        if has_glyph(font, c):
            return c
    return None


def render_glyph(ch, font):
    """1文字を白で描いた L モード画像（インク部分だけに切り抜いたもの）を返す。"""
    tile = Image.new("L", (CHAR_SIZE * 2, CHAR_SIZE * 2), 0)
    ImageDraw.Draw(tile).text((CHAR_SIZE, CHAR_SIZE), ch, font=font, fill=255, anchor="mm")
    bbox = tile.getbbox()
    if bbox is None:
        return None
    glyph = tile.crop(bbox)
    if ch in ROTATE_CHARS:
        glyph = glyph.transpose(Image.Transpose.ROTATE_270)  # 時計回りに90度
    return glyph


def render_vertical(text, font_path, color):
    """縦書きの透過PNG（RGBA Image）を作る。"""
    font = get_font(font_path)
    text = [resolve_char(font, ch) for ch in text]
    pitch = int(CHAR_SIZE * CHAR_PITCH)
    width = CHAR_SIZE * 3
    height = pitch * len(text) + CHAR_SIZE * 2
    canvas = Image.new("L", (width, height), 0)

    for i, ch in enumerate(text):
        if ch is None:
            continue
        glyph = render_glyph(ch, font)
        if glyph is None:
            continue
        cell_top = CHAR_SIZE + pitch * i
        if ch in SMALL_KANA:  # 枠の右上に寄せる
            x = width // 2 + int(CHAR_SIZE * SMALL_KANA_RIGHT) - glyph.width
            y = cell_top + int(CHAR_SIZE * SMALL_KANA_TOP)
        else:  # 中央揃え
            x = width // 2 - glyph.width // 2
            y = cell_top + pitch // 2 - glyph.height // 2
        layer = Image.new("L", canvas.size, 0)
        layer.paste(glyph, (x, y))
        canvas = ImageChops.lighter(canvas, layer)  # 重なっても前の字を消さない

    bbox = canvas.getbbox()
    if bbox is None:
        return None
    m = int(CHAR_SIZE * MARGIN)
    l, t, r, b = bbox
    alpha = canvas.crop((max(l - m, 0), max(t - m, 0), min(r + m, width), min(b + m, height)))
    img = Image.new("RGBA", alpha.size, color)
    img.putalpha(alpha)
    return img


def checkerboard_preview(img, cell=24):
    """透過が分かるよう市松模様の上に重ねたプレビュー画像。"""
    bg = Image.new("RGBA", img.size, "#ffffff")
    d = ImageDraw.Draw(bg)
    for y in range(0, img.height, cell):
        for x in range(0, img.width, cell):
            if (x // cell + y // cell) % 2:
                d.rectangle([x, y, x + cell - 1, y + cell - 1], fill="#d9d9d9")
    return Image.alpha_composite(bg, img)


def validate(text):
    """エラーメッセージを返す（問題なければ None）。"""
    if not text:
        return "文字を入力してください。"
    if len(text) > MAX_CHARS:
        return f"{MAX_CHARS}文字以内で入力してください（いま {len(text)} 文字）。"
    if not ALLOWED.match(text):
        return "使えるのは漢字・ひらがな・カタカナ（と「ー」「〜」「々」）だけです。"
    return None


# ===== 画面 =====
st.set_page_config(page_title="毛筆 縦書き", page_icon="🖌")
st.title("🖌 毛筆 縦書き PNG")

fonts = load_font_list()
if not fonts:
    st.error("フォントが見つかりません。fonts.json を確認して docker compose up -d --build してください。")
    st.stop()

text = st.text_input("文字（1〜5文字）", value="一期一会")
font_name = st.selectbox("フォント", list(fonts.keys()))
color_name = st.radio("文字色", list(COLORS.keys()), horizontal=True)

text = unicodedata.normalize("NFC", text.strip())
error = validate(text)
if error:
    st.error(error)
    st.stop()

missing = [ch for ch in text if resolve_char(get_font(fonts[font_name]), ch) is None]
if missing:
    st.error(f"「{'」「'.join(dict.fromkeys(missing))}」は {font_name} に入っていません。別のフォントを選んでください。")
    st.stop()

img = render_vertical(text, fonts[font_name], COLORS[color_name])
if img is None:
    st.error("このフォントでは描画できませんでした。")
    st.stop()

col, _ = st.columns([1, 2])
with col:
    st.image(checkerboard_preview(img), use_container_width=True)

buf = io.BytesIO()
img.save(buf, format="PNG")
st.download_button(
    "PNGをダウンロード",
    data=buf.getvalue(),
    file_name=f"{text}_{font_name.replace(' ', '')}.png",
    mime="image/png",
)
