#!/usr/bin/env python3
"""Compatibility entry point for the single canonical EOT icon generator."""

from pathlib import Path
from runpy import run_path

ROOT = Path(__file__).resolve().parents[1]
run_path(str(ROOT / "tooling" / "generate_platform_icons.py"), run_name="__main__")
