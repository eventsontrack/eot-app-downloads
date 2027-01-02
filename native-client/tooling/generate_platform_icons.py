#!/usr/bin/env python3
"""Generate native platform icon assets from the supplied official EOT mark.

This is asset generation only. It never invokes Flutter build or creates an app
package. Run from native-client/ or pass --root to point at this directory.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

from PIL import Image

RESAMPLING = Image.Resampling.LANCZOS


def render(source: Image.Image, size: tuple[int, int], destination: Path) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    source.resize(size, RESAMPLING).save(destination, format="PNG", optimize=True)


def pixel_size(size: str, scale: str) -> tuple[int, int]:
    width, height = (float(part) for part in size.lower().split("x", 1))
    multiplier = float(scale.rstrip("x"))
    return round(width * multiplier), round(height * multiplier)


def render_asset_catalog(source: Image.Image, catalog: Path) -> int:
    metadata_path = catalog / "Contents.json"
    metadata = json.loads(metadata_path.read_text(encoding="utf-8"))
    count = 0
    for image in metadata.get("images", []):
        filename = image.get("filename")
        if not filename:
            continue
        size = image.get("size")
        scale = image.get("scale", "1x")
        if not size:
            raise ValueError(f"Missing logical size in {metadata_path}: {image}")
        render(source, pixel_size(size, scale), catalog / filename)
        count += 1
    return count


def render_android_icons(source: Image.Image, root: Path) -> int:
    """Create density icons and correctly layered Android adaptive icons."""
    from PIL import ImageDraw

    density_sizes = {
        "mdpi": 48,
        "hdpi": 72,
        "xhdpi": 96,
        "xxhdpi": 144,
        "xxxhdpi": 192,
    }
    count = 0
    for density, size in density_sizes.items():
        folder = root / "android/app/src/main/res" / f"mipmap-{density}"
        render(source, (size, size), folder / "ic_launcher.png")

        # The legacy round icon must have transparent corners, not a square
        # image merely renamed as a round resource.
        round_icon = source.resize((size, size), RESAMPLING).convert("RGBA")
        mask = Image.new("L", (size, size), 0)
        ImageDraw.Draw(mask).ellipse((0, 0, size - 1, size - 1), fill=255)
        round_icon.putalpha(mask)
        round_path = folder / "ic_launcher_round.png"
        round_path.parent.mkdir(parents=True, exist_ok=True)
        round_icon.save(round_path, format="PNG", optimize=True)
        count += 2

    # Android adaptive icons use a 108dp canvas with a 72dp central safe area.
    # The artwork's pure-black pixels become transparent so the native black
    # background layer fills the negative space without an inset square.
    foreground = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    mark = source.resize((288, 288), RESAMPLING).convert("RGBA")
    pixels = mark.load()
    for y in range(mark.height):
        for x in range(mark.width):
            red, green, blue, alpha = pixels[x, y]
            if red <= 1 and green <= 1 and blue <= 1:
                pixels[x, y] = (0, 0, 0, 0)
    foreground.alpha_composite(mark, (72, 72))
    destination = root / "android/app/src/main/res/drawable-nodpi/eot_app_icon_foreground.png"
    destination.parent.mkdir(parents=True, exist_ok=True)
    foreground.save(destination, format="PNG", optimize=True)
    return count + 1


def generate(root: Path) -> None:
    source_path = root / "assets/branding/eot-official-app-icon.webp"
    if not source_path.is_file():
        raise FileNotFoundError(f"Official EOT icon source not found: {source_path}")

    with Image.open(source_path) as image:
        source = image.convert("RGBA")

    ios_catalog = root / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    mac_catalog = root / "macos/Runner/Assets.xcassets/AppIcon.appiconset"
    ios_count = render_asset_catalog(source, ios_catalog)
    mac_count = render_asset_catalog(source, mac_catalog)

    launch_catalog = root / "ios/Runner/Assets.xcassets/LaunchImage.imageset"
    for filename, size in (
        ("LaunchImage.png", 120),
        ("LaunchImage@2x.png", 240),
        ("LaunchImage@3x.png", 360),
    ):
        render(source, (size, size), launch_catalog / filename)

    windows_icon = root / "windows/runner/resources/app_icon.ico"
    windows_icon.parent.mkdir(parents=True, exist_ok=True)
    source.save(
        windows_icon,
        format="ICO",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )

    android_count = render_android_icons(source, root)

    # Keep all in-app and compatibility branding assets tied to this source.
    render(source, (256, 256), root / "assets/branding/eot-app-icon.png")
    render(source, (256, 256), root / "assets/branding/eot-app-icon-256.png")
    source.resize((256, 256), RESAMPLING).save(
        root / "assets/branding/eot-app-icon-256.webp",
        format="WEBP",
        quality=90,
        method=6,
    )

    print(
        f"Generated EOT icon assets: {ios_count} iOS sizes, "
        f"{mac_count} macOS sizes, {android_count} Android launcher assets, "
        "3 iOS launch images, Windows ICO and Flutter header asset."
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    args = parser.parse_args()
    generate(args.root.resolve())
