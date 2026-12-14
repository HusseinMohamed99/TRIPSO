# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow==12.2.0"]
# ///
"""Run 'uv run tool/compress_assets.py' from a checkout with original images.

Only oversized photos and the sign-in PNG are replaced, so reruns skip
already resized files. Restore originals before changing encoder settings.
Review the diff and images, then run flutter analyze and flutter test.

Android releases from a locally configured checkout with release signing:
  flutter build apk --release --split-per-abi
    Distribute the matching app-<abi>-release.apk from build/app/outputs/flutter-apk/.
  flutter build appbundle --release
    Upload build/app/outputs/bundle/release/app-release.aab to Google Play.
Keep signing keys, local properties and build outputs outside version control.
"""

from pathlib import Path

from PIL import Image, ImageOps

ASSETS = Path(__file__).resolve().parents[1] / "assets"
LIMIT = 1600


def total_bytes():
    return sum(path.stat().st_size for path in ASSETS.rglob("*") if path.is_file())


def compress(path):
    jpeg = path.suffix.lower() in {".jpg", ".jpeg"}
    if not jpeg and path != ASSETS / "images" / "sign in.png":
        return
    with Image.open(path) as source:
        if max(source.size) <= LIMIT:
            return
        image = ImageOps.exif_transpose(source)
        if jpeg and image.mode != "RGB":
            image = image.convert("RGB")
        image.thumbnail((LIMIT, LIMIT), Image.Resampling.LANCZOS)
    options = dict(quality=82, progressive=True) if jpeg else {}
    image.save(path, optimize=True, **options)
    print(path.relative_to(ASSETS), image.size, path.stat().st_size)


if __name__ == "__main__":
    before = total_bytes()
    for asset in sorted(ASSETS.rglob("*")):
        compress(asset)
    after = total_bytes()
    print(f"{before:,} -> {after:,} bytes ({1 - after / before:.2%} saved)")
