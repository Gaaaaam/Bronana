from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RES_RE = re.compile(r"res://([^\"'`()\s]+)")
LINK_RE = re.compile(r"\[[^\]]+\]\(([^)]+)\)")


def fail(message: str) -> None:
    print(f"ERROR: {message}")
    raise SystemExit(1)


def main() -> int:
    required = [
        ROOT / "project.godot",
        ROOT / "scenes/main.tscn",
        ROOT / "scripts/main.gd",
        ROOT / "scripts/entities/enemy.gd",
        ROOT / "scripts/entities/detached_banana.gd",
        ROOT / "scripts/entities/peel.gd",
    ]
    for path in required:
        if not path.exists():
            fail(f"missing required file: {path.relative_to(ROOT)}")

    references = []
    for path in [*ROOT.rglob("*.gd"), *ROOT.rglob("*.tscn"), ROOT / "project.godot"]:
        if path.is_file():
            references.extend((path, match.group(1)) for match in RES_RE.finditer(path.read_text(encoding="utf-8")))
    for source, target in references:
        if not (ROOT / target).exists():
            fail(f"unresolved res:// reference in {source.relative_to(ROOT)}: {target}")

    for path in ROOT.rglob("*.md"):
        if not path.is_file():
            continue
        for match in LINK_RE.finditer(path.read_text(encoding="utf-8")):
            target = match.group(1)
            if target.startswith(("http://", "https://", "#")):
                continue
            if not (path.parent / target).exists():
                fail(f"unresolved Markdown link in {path.relative_to(ROOT)}: {target}")

    try:
        from PIL import Image
    except ImportError:
        print("WARN: Pillow is not installed; skipped PNG checks.")
    else:
        expected = {
            "assets/art/characters/bronana_bunch_v1.png": "RGBA",
            "assets/art/characters/banana_poison_bait_v1.png": "RGBA",
            "assets/art/enemies/monkey_chaser_v1.png": "RGBA",
            "assets/art/enemies/gorilla_elite_v1.png": "RGBA",
            "assets/art/effects/banana_peel_trap_v1.png": "RGBA",
            "assets/art/environments/orchard_arena_concept_v1.png": "RGB",
        }
        for relative, mode in expected.items():
            path = ROOT / relative
            if not path.exists():
                fail(f"missing art asset: {relative}")
            image = Image.open(path)
            if image.mode != mode:
                fail(f"unexpected image mode for {relative}: {image.mode}, expected {mode}")
            if mode == "RGBA" and image.getchannel("A").getbbox() is None:
                fail(f"transparent asset has no visible pixels: {relative}")

    print("Bronana static validation passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
