"""Copy approved Priest QA artwork verbatim and record its provenance."""
from pathlib import Path
import hashlib
import json
import shutil

workspace = Path(r"C:\Users\Valhaimerd\Desktop\resources")
project = Path(__file__).resolve().parents[1]
skill_root = workspace / "character definitions" / "Priest" / "Skills"
target = project / "assets" / "characters" / "priest" / "skills"
target.mkdir(parents=True, exist_ok=True)
manifest = {"assets": {}, "icons": {}}
prefixes = {"Basic Staff Attack": "basic", "Radiant Burst": "radiant", "Penance": "penance", "Circle of Healing": "circle", "Barrier": "barrier"}
for folder, prefix in prefixes.items():
    records = list((skill_root / folder).glob("*.json"))
    if len(records) != 1:
        raise RuntimeError(f"Expected one animation registry in {folder}")
    registry = json.loads(records[0].read_text(encoding="utf-8"))
    for name, record in registry.get("animations", registry.get("actions", {})).items():
        native = record["native"]
        source = records[0].parent / native["path"]
        digest = hashlib.sha256(source.read_bytes()).hexdigest()
        if digest != native["sha256"] or "approved" not in record["status"]:
            raise RuntimeError(f"Unapproved or changed source: {source}")
        dest = target / source.name
        shutil.copyfile(source, dest)
        cell = native.get("frame_size", native.get("cell"))[0]
        durations = record.get("gif", {}).get("durations_ms", [])
        fps = 1000 / durations[0] if durations else 20
        manifest["assets"][prefix + "_" + name] = {
            "path": "res://" + dest.relative_to(project).as_posix(),
            "workspace_source": str(source), "sha256": digest,
            "frames": native["size"][0] // cell, "cell": cell,
            "fps": fps, "loop": bool(record.get("gif", {}).get("loop", False)),
            "review": record["status"]}
for name in ["Radiant Burst", "Penance", "Circle of Healing", "Barrier", "Healing Focus"]:
    source = workspace / "icons and layouts" / "Skills" / "Icons" / "Priest" / (name + ".png")
    dest = project / "assets" / "ui" / "phase2" / "Priest" / source.name
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, dest)
    manifest["icons"][name] = {"path": "res://" + dest.relative_to(project).as_posix(), "sha256": hashlib.sha256(source.read_bytes()).hexdigest()}
body_registry = json.loads((workspace / "character definitions" / "Priest" / "priest_staff_animations.json").read_text(encoding="utf-8"))
for name, rel, start, count, fps, loop in [
    ("cast_enter", "Channeling/RENDERED_PRIEST_STAFF_CHANNELING_V1.png", 0, 2, 8, False),
    ("cast_hold", "Channeling/RENDERED_PRIEST_STAFF_CHANNELING_V1.png", 2, 6, 6, True),
    ("cast_release", "Cast Release/RENDERED_PRIEST_STAFF_CAST_RELEASE_V1.png", 0, 8, 10, False),
]:
    source = workspace / "character definitions" / "Priest" / rel
    record = body_registry["exports"]["channeling" if name != "cast_release" else "cast_release"]
    if record["status"] != "active" or hashlib.sha256(source.read_bytes()).hexdigest() != record["hashes"]["native"]:
        raise RuntimeError(f"Body animation is not the selected registry asset: {source}")
    dest = project / "assets" / "characters" / "priest" / source.name
    shutil.copyfile(source, dest)
    manifest["assets"][name] = {"path": "res://" + dest.relative_to(project).as_posix(), "workspace_source": str(source), "sha256": hashlib.sha256(source.read_bytes()).hexdigest(), "start": start, "frames": count, "cell": 64, "fps": fps, "loop": loop}
(project / "docs" / "priest-phase2-manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
print(f"Copied {len(manifest['assets'])} approved animations and {len(manifest['icons'])} icons")
