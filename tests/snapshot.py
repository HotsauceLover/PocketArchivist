"""Audit every shipped row and exercise a small refresh without network access."""
import copy
import json
from pathlib import Path
import re
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
import refresh_drops as drops


def check_bundle():
    drops.verify(drops.ADDON)
    notes = (drops.ADDON / "DROP-DATA.txt").read_text(encoding="utf-8")
    content = (drops.ADDON / "DropData.lua").read_text(encoding="utf-8")
    assert re.search(r'archive.dropDate = "([\d-]+)"', content)[1] in notes
    items, pairs = set(), set()
    for line in content.split("archive.dropRows = {\n", 1)[1].splitlines():
        if line == "}":
            break
        match = re.fullmatch(r'    \[(\d+)\] = "([0-9, ]+)",', line)
        assert match, line[:50]
        item = drops.positive_id(match[1])
        assert item not in items
        items.add(item)
        for values in match[2].split():
            npc, found, opened, lootable, kills = map(int, values.split(","))
            assert npc > 0 and 0 < found <= opened <= lootable <= kills
            assert (item, npc) not in pairs
            pairs.add((item, npc))
    assert len(items) and len(pairs) and f"Items: {len(items)}   Pairs: {len(pairs)}" in notes
    print(f"{len(items)} items, {len(pairs)} unique positive pairs and attribution verified")
    return notes.split("Upstream LICENSE-DATA follows\n\n", 1)[1]


def check_refresh(license_text):
    source = {
        "built": 1797777465, "attribution": drops.CREDIT, "license": drops.LICENSE,
        "imports": [dict(id=key, license=value, name=key,
                         url="https://example.org", notice=key,
                         copyright="Everloot contributors" if key == "everloot" else key)
                    for key, value in drops.IMPORTS.items()],
        "mobs": {"42": {"buckets": {
            "1": dict(kills=20, lootable=15, opened=10, items={"9": {"drops": 3, "qty": 90}}),
            "3": dict(kills=30, lootable=30, opened=30, items={"9": {"drops": 7}}),
            "5": dict(kills=3, lootable=0, opened=0, items={})},
            "skins": {"items": {"88": {"drops": 8}}}}},
    }
    revision = "d" * 40

    def generate(data):
        return drops.generate(json.dumps(data).encode(), license_text, revision)

    payload, notices = generate(source)
    assert b'[9] = "42,10,40,45,53"' in payload and b"[88]" not in payload
    assert generate(source) == (payload, notices)
    assert drops.CREDIT.encode() in payload
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        (folder / "DropData.lua").write_bytes(payload)
        (folder / "DROP-DATA.txt").write_bytes(notices)
        for field, value in [("license", "other"), ("attribution", ""), ("imports", []),
                             ("mobs", {}), ("built", 100)]:
            try:
                drops.refresh(folder, json.dumps({**source, field: value}).encode(), license_text, revision)
            except ValueError:
                pass
            else:
                raise AssertionError(field)
            assert (folder / "DropData.lua").read_bytes() == payload
            assert (folder / "DROP-DATA.txt").read_bytes() == notices
        bad = copy.deepcopy(source)
        bad["mobs"]["42"]["buckets"]["1"]["items"]["9"]["drops"] = 11
        try:
            generate(bad)
        except ValueError:
            pass
        else:
            raise AssertionError("Impossible counts accepted")
        drops.refresh(folder, json.dumps(source).encode(), license_text, revision)
        drops.verify(folder)
        (folder / "DropData.lua").write_bytes(payload + b" ")
        try:
            drops.verify(folder)
        except ValueError:
            pass
        else:
            raise AssertionError("Changed payload accepted")


check_refresh(check_bundle())
