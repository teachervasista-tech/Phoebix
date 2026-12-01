"""Makes the app icons from assets/brand/phoebix.png (the house-and-flask logo on navy):

* Android launcher icons, legacy and adaptive, into android/app/src/main/res
* the Windows icon, into windows/runner/resources/app_icon.ico
* the Play Store icon (512 x 512) and feature graphic (1024 x 500), into store/

Run from the app folder:  python tool/make_icons.py   (needs Pillow)
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

APP = Path(__file__).resolve().parents[1]
LOGO = APP / "assets" / "brand" / "phoebix.png"
RES = APP / "android" / "app" / "src" / "main" / "res"
STORE = APP / "store"
FONT_BOLD = APP / "assets" / "fonts" / "Roboto-Bold.ttf"
FONT = APP / "assets" / "fonts" / "Roboto-Regular.ttf"

# The house and flask, without the word under them.
ART_BOX = (170, 120, 810, 760)
DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}


def art():
    logo = Image.open(LOGO).convert("RGB")
    return logo.crop(ART_BOX), logo.getpixel((8, 8))


def on_navy(size, scale, navy, crop):
    """A square of `size` px, navy, with the art filling `scale` of it."""
    canvas = Image.new("RGB", (size, size), navy)
    inner = round(size * scale)
    canvas.paste(crop.resize((inner, inner), Image.LANCZOS), ((size - inner) // 2, (size - inner) // 2))
    return canvas


def rounded(image, radius_ratio=0.18):
    mask = Image.new("L", image.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, image.width - 1, image.height - 1),
                                           radius=round(image.width * radius_ratio), fill=255)
    out = image.convert("RGBA")
    out.putalpha(mask)
    return out


def main():
    crop, navy = art()
    hex_navy = "#%02X%02X%02X" % navy
    for name, factor in DENSITIES.items():
        folder = RES / f"mipmap-{name}"
        folder.mkdir(parents=True, exist_ok=True)
        legacy = round(48 * factor)
        rounded(on_navy(legacy, 0.86, navy, crop)).save(folder / "ic_launcher.png")
        # Adaptive foreground: 108 dp, with the art inside the 66 dp safe circle.
        foreground = round(108 * factor)
        on_navy(foreground, 0.56, navy, crop).save(folder / "ic_launcher_foreground.png")
    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '</adaptive-icon>\n', encoding="utf-8")
    values = RES / "values"
    values.mkdir(exist_ok=True)
    (values / "ic_launcher_background.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
        f'    <color name="ic_launcher_background">{hex_navy}</color>\n</resources>\n', encoding="utf-8")

    ico = rounded(on_navy(256, 0.86, navy, crop))
    ico.save(APP / "windows" / "runner" / "resources" / "app_icon.ico",
             sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])

    STORE.mkdir(exist_ok=True)
    on_navy(512, 0.8, navy, crop).save(STORE / "play-icon-512.png")
    feature = Image.new("RGB", (1024, 500), navy)
    feature.paste(crop.resize((360, 360), Image.LANCZOS), (60, 70))
    draw = ImageDraw.Draw(feature)
    draw.text((470, 150), "Phoebix", font=ImageFont.truetype(str(FONT_BOLD), 96), fill="white")
    draw.text((474, 275), "Pharmacy billing, stock and GST", font=ImageFont.truetype(str(FONT), 31),
              fill=(200, 222, 245))
    draw.text((474, 318), "on your phone, with your shop PC", font=ImageFont.truetype(str(FONT), 31),
              fill=(200, 222, 245))
    feature.save(STORE / "play-feature-graphic.png")
    print("icons written")


if __name__ == "__main__":
    main()
