#!/usr/bin/env python3
"""Generate EOT's native app icons from the official supplied app mark.

This only creates image assets. It does not compile or package an application.
Run from the repository root: python native-client/tool/generate_platform_icons.py
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets/branding/eot-app-icon-256.png"
RESAMPLE = Image.Resampling.LANCZOS


def render(source: Image.Image, destination: Path, size: tuple[int, int]) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    source.resize(size, RESAMPLE).save(destination, format="PNG", optimize=True)


def dimensions(logical_size: str, scale: str) -> tuple[int, int]:
    width, height = (float(value) for value in logical_size.split("x", 1))
    multiplier = float(scale[:-1]) if scale.endswith("x") else 1.0
    return round(width * multiplier), round(height * multiplier)


def render_catalogue(source: Image.Image, catalogue: Path) -> int:
    metadata_path = catalogue / "Contents.json"
    metadata = json.loads(metadata_path.read_text(encoding="utf-8"))
    count = 0
    for entry in metadata.get("images", []):
        filename = entry.get("filename")
        if not filename:
            continue
        logical_size = entry.get("size")
        if not logical_size:
            raise ValueError(f"Missing image size in {metadata_path}: {entry}")
        render(source, catalogue / filename, dimensions(logical_size, entry.get("scale", "1x")))
        count += 1
    return count


def main() -> None:
    if not SOURCE.is_file():
        raise FileNotFoundError(f"Official EOT icon source is missing: {SOURCE}")

    with Image.open(SOURCE) as opened:
        source = opened.convert("RGBA")

    asset_copy = ROOT / "assets/branding/eot-app-icon.png"
    render(source, asset_copy, (256, 256))

    ios_count = render_catalogue(source, ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset")
    mac_count = render_catalogue(source, ROOT / "macos/Runner/Assets.xcassets/AppIcon.appiconset")

    launch_images = ROOT / "ios/Runner/Assets.xcassets/LaunchImage.imageset"
    for filename, size in (
        ("LaunchImage.png", 120),
        ("LaunchImage@2x.png", 240),
        ("LaunchImage@3x.png", 360),
    ):
        render(source, launch_images / filename, (size, size))

    windows_icon = ROOT / "windows/runner/resources/app_icon.ico"
    windows_icon.parent.mkdir(parents=True, exist_ok=True)
    source.save(
        windows_icon,
        format="ICO",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )

    print(
        f"EOT icon assets generated: {ios_count} iOS slots, {mac_count} macOS slots, "
        "3 iOS launch images, Windows ICO and Flutter header asset."
    )


if __name__ == "__main__":
    main()
