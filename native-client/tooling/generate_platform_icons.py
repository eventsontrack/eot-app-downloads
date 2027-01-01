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
        if size:
            dimensions = pixel_size(size, scale)
        else:
            raise ValueError(f"Missing logical size in {metadata_path}: {image}")
        render(source, dimensions, catalog / filename)
        count += 1
    return count


def generate(root: Path) -> None:
    source_path = root / "assets/branding/eot-app-icon-256.webp"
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

    print(
        f"Generated EOT icon assets: {ios_count} iOS sizes, "
        f"{mac_count} macOS sizes, 3 launch images, and Windows ICO."
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    args = parser.parse_args()
    generate(args.root.resolve())
