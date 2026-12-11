from pathlib import Path
import hashlib
import json
import shutil

workspace = Path(r"C:\Users\Valhaimerd\Desktop\resources")
project = Path(__file__).resolve().parents[1]
arcane = workspace / "character definitions" / "Arcane Mage"
skills = arcane / "Skills"
destination = project / "assets" / "characters" / "arcane_mage" / "skills"
destination.mkdir(parents=True, exist_ok=True)
manifest = {"assets": {}, "icons": {}}


def copy_record(key, directory, record, default_status=""):
    native = record["native"]
    path = directory / native.get("path", native.get("file"))
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if digest != native["sha256"]:
        raise ValueError(f"Hash mismatch: {path}")
    status = record.get("status", default_status)
    if "approved" not in status:
        raise ValueError(f"Source approval not recorded: {path}")
    target = destination / path.name
    shutil.copyfile(path, target)
    preview = record.get("gif", {})
    durations = preview.get("durations_ms", preview.get("duration_ms", []))
    fps = 1000.0 / durations[0] if isinstance(durations, list) and durations else 10.0
    manifest["assets"][key] = {
        "path": "res://" + target.relative_to(project).as_posix(),
        "workspace_source": str(path), "sha256": digest,
        "frames": native["size"][0] // 64, "cell": 64,
        "fps": fps, "loop": bool(preview.get("loop", False)), "review": status,
    }


basic_dir = skills / "Basic Staff Attack"
basic = json.loads((basic_dir / "arcanemage_staff_basic_attack_effects.json").read_text(encoding="utf-8"))
for action, record in basic["actions"].items():
    copy_record("basic_" + action, basic_dir, record)

for folder, filename, prefix in [
    ("Arcane Blast", "arcane_mage_staff_arcaneblast_animations.json", "blast"),
    ("Arcane Missiles", "arcane_mage_staff_arcanemissiles_animations.json", "missiles"),
    ("Arcane Beam", "arcane_mage_staff_arcanebeam_animations.json", "beam"),
    ("Burst Blink", "arcane_mage_staff_burstblink_animations.json", "blink"),
    ("Fissile Magic", "arcane_mage_staff_fissilemagic_animations.json", "fissile"),
]:
    directory = skills / folder
    data = json.loads((directory / filename).read_text(encoding="utf-8"))
    for action, record in data.get("animations", data.get("actions", {})).items():
        copy_record(prefix + "_" + action, directory, record, data.get("status", ""))

for name in ["Arcane Blast", "Arcane Missiles", "Arcane Beam", "Burst Blink", "Fissile Magic"]:
    source = workspace / "icons and layouts" / "Skills" / "Icons" / "Arcane Mage" / (name + ".png")
    target = project / "assets" / "ui" / "phase2" / "Arcane Mage" / source.name
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, target)
    manifest["icons"][name] = {"path": "res://" + target.relative_to(project).as_posix(), "sha256": hashlib.sha256(source.read_bytes()).hexdigest()}

registry = json.loads((arcane / "arcane_mage_staff_animations.json").read_text(encoding="utf-8"))
for name in ["cast_enter", "cast_hold", "cast_release"]:
    action = registry["animations"][name]
    source = arcane / action["sheet"]
    target = project / "assets" / "characters" / "arcane_mage" / source.name
    shutil.copyfile(source, target)
    manifest["assets"][name] = {"path": "res://" + target.relative_to(project).as_posix(), "workspace_source": str(source), "sha256": hashlib.sha256(source.read_bytes()).hexdigest(), "indices": [x[0] for x in action["frames"]], "frames": len(action["frames"]), "cell": 64, "fps": action["fps"], "loop": action["loop"]}

(project / "docs" / "arcane-mage-phase2-manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
print(f"Copied {len(manifest['assets'])} Arcane animations and {len(manifest['icons'])} icons")
