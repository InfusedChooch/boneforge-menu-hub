"""Rebuild this specific DRG binary with optional changes to verified UI captions."""
import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ORIGINAL = ROOT / "Deep Rock Galactic_Internal.dll"
DIGEST = "19e979974ab9a753ba6f04008e5d8de729dc740f8f477f9913573b37d7e26dc7"

# Raw-file positions, not game addresses. Each literal has a single direct UI reference.
CAPTIONS = {
    "Draw Health Bar": 0x1AA6C8,
    "Draw Health Bar Percentage": 0x1AA6D8,
    "Hide at Full Health": 0x1AA6F8,
    "Shield Bar": 0x1AA710,
    "Health Bar Opacity": 0x1AA720,
    "Save Settings": 0x1AA890,
    "Load Settings": 0x1AA8A0,
    "Auto-save": 0x1AA8B0,
    "New profile name": 0x1AA900,
    "Save As Profile": 0x1AA928,
    "Delete Profile": 0x1AA938,
    "Crew Panel": 0x1ABA28,
}


def rebuild(original, captions):
    if hashlib.sha256(original).hexdigest() != DIGEST:
        raise ValueError("Unknown reference DLL. Inspect the new build before changing the map.")
    if not isinstance(captions, dict):
        raise ValueError("Captions must be a JSON object.")
    data = bytearray(original)
    for label, text in captions.items():
        if label not in CAPTIONS:
            raise ValueError(f"Unmapped caption: {label}")
        if not isinstance(text, str) or not text.strip() or not text.isascii() or not text.isprintable():
            raise ValueError(f"{label}: supply nonempty printable ASCII text.")
        if len(text) > len(label) or "#" in text or "%" in text:
            raise ValueError(f"{label}: maximum {len(label)} characters; # and % are reserved.")
        start = CAPTIONS[label]
        old = label.encode("ascii") + b"\0"
        if original[start:start + len(old)] != old:
            raise ValueError(f"Caption storage mismatch: {label}")
        data[start:start + len(old)] = text.encode("ascii").ljust(len(old), b"\0")
    return data


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--original", type=Path, default=ORIGINAL)
    parser.add_argument("--captions", type=Path, default=Path(__file__).with_name("captions.json"))
    parser.add_argument("--output", type=Path)
    parser.add_argument("--list", action="store_true", help="List the editable labels and byte limits")
    args = parser.parse_args()
    if args.list:
        for label in CAPTIONS:
            print(f"{len(label):2}  {label}")
        return
    if not args.output:
        parser.error("Supply --output with a new DLL filename, or use --list.")
    try:
        blob = rebuild(args.original.read_bytes(), json.loads(args.captions.read_text(encoding="utf-8-sig")))
        args.output.parent.mkdir(parents=True, exist_ok=True)
        with args.output.open("xb") as output:
            output.write(blob)
    except (OSError, ValueError) as error:
        parser.exit(1, f"{error}\n")
    print(f"{hashlib.sha256(blob).hexdigest()}  {args.output}")


if __name__ == "__main__":
    main()
