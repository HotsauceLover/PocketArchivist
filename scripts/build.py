"""Produce the installable ZIP from the add-on manifest."""
import argparse
from pathlib import Path
import re
import xml.etree.ElementTree as ET
import zipfile

from refresh_drops import verify as verify_drops

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / "PocketArchivist"


def build(destination, tag=None):
    toc = ADDON / "PocketArchivist.toc"
    lines = toc.read_text(encoding="utf-8").splitlines()
    version = next(line.removeprefix("## Version: ").strip() for line in lines if line.startswith("## Version: "))
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+(?:-(?:alpha|beta)\.[0-9]+)?", version):
        raise ValueError(f"Invalid manifest version {version!r}")
    if tag and tag != "v" + version:
        raise ValueError(f"Tag {tag!r} and manifest version {version!r} disagree")
    binding_file = ADDON / "Bindings.xml"
    bindings = ET.parse(binding_file).getroot()
    if bindings.tag != "Bindings" or not bindings.findall("Binding"):
        raise ValueError("Bindings.xml must declare the add-on bindings")
    verify_drops(ADDON)
    files = [toc, binding_file, ADDON / "README.txt", ADDON / "DROP-DATA.txt"]
    for line in lines:
        line = line.strip()
        if line and not line.startswith("#"):
            path = (ADDON / line.replace("\\", "/")).resolve()
            if not path.is_relative_to(ADDON) or not path.is_file():
                raise ValueError(f"Missing or invalid manifest file {line!r}")
            files.append(path)
    entries = {path.relative_to(ROOT).as_posix(): path for path in files}
    entries[f"{ADDON.name}/LICENSE"] = ROOT / "LICENSE"
    destination.mkdir(parents=True, exist_ok=True)
    target = destination / f"PocketArchivist-{version}.zip"
    with zipfile.ZipFile(target, "w", compression=zipfile.ZIP_DEFLATED) as archive:
        for name, path in sorted(entries.items()):
            info = zipfile.ZipInfo(name, date_time=(1980, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            archive.writestr(info, path.read_bytes(), compress_type=zipfile.ZIP_DEFLATED)
    return target


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tag", help="Require this Git tag to match the manifest")
    parser.add_argument("--out", type=Path, default=ROOT / "dist")
    args = parser.parse_args()
    print(build(args.out, args.tag))
