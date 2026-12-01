"""Turns build/icon/*.png into Android launcher icons (legacy + adaptive)."""
from pathlib import Path
from PIL import Image

res = Path(__file__).resolve().parent.parent / "android/app/src/main/res"
full = Image.open("build/icon/full.png").convert("RGBA")
fg = Image.open("build/icon/foreground.png").convert("RGBA")
for name, legacy in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
    d = res / f"mipmap-{name}"
    d.mkdir(exist_ok=True)
    # legacy icon: rounded square
    icon = full.resize((legacy, legacy), Image.LANCZOS)
    mask = Image.new("L", (legacy, legacy), 0)
    from PIL import ImageDraw
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, legacy - 1, legacy - 1), radius=legacy // 5, fill=255)
    icon.putalpha(mask)
    icon.save(d / "ic_launcher.png")
    fsize = legacy * 108 // 48
    fg.resize((fsize, fsize), Image.LANCZOS).save(d / "ic_launcher_foreground.png")
any_dpi = res / "mipmap-anydpi-v26"
any_dpi.mkdir(exist_ok=True)
(any_dpi / "ic_launcher.xml").write_text("""<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
""")
print("icons written")
