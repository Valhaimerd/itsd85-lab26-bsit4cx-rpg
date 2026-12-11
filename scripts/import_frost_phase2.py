from pathlib import Path
import hashlib
import json
import shutil

workspace = Path(r"C:\Users\Valhaimerd\Desktop\resources")
project = Path(__file__).resolve().parents[1]
frost = workspace / "character definitions" / "Frost Mage"
skills = frost / "Skills"
destination = project / "assets" / "characters" / "frost_mage" / "skills"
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
    durations = preview.get("durations_ms", preview.get("frame_duration_ms", preview.get("duration_ms", preview.get("decoded_frame_durations_ms", []))))
    fps = 1000.0 / durations[0] if durations else 10.0
    manifest["assets"][key] = {"path": "res://" + target.relative_to(project).as_posix(), "workspace_source": str(path), "sha256": digest, "frames": native["size"][0] // 64, "cell": 64, "fps": fps, "loop": bool(preview.get("loop", False)), "review": status}


basic_dir = skills / "Basic Staff Attack"
basic = json.loads((basic_dir / "frostmage_staff_basic_attack_effects.json").read_text(encoding="utf-8"))
for action, record in basic["actions"].items():
    copy_record("basic_" + action, basic_dir, record)

for folder, filename, prefix in [
    ("Icicle", "frost_mage_staff_icicle_animations.json", "icicle"),
    ("Frost Nova", "frost_mage_staff_frostnova_animations.json", "nova"),
    ("Ice Lance", "frost_mage_staff_icelance_animations.json", "lance"),
    ("Blizzard", "frost_mage_staff_blizzard_animations.json", "blizzard"),
    ("Frozen", "frost_mage_staff_frozen_animations.json", "frozen"),
]:
    directory = skills / folder
    data = json.loads((directory / filename).read_text(encoding="utf-8"))
    for action, record in data["animations"].items():
        if "variants" in record:
            for variant in record["variants"]:
                copy_record(prefix + ("_shard_" if action == "falling_ice_variants" else "_impact_") + str(variant["variant"]), directory, variant, record["status"])
        else:
            copy_record(prefix + "_" + action, directory, record, data.get("status", ""))

directory = skills / "Chilling"
record = json.loads((directory / "frost_mage_staff_chilling_animations.json").read_text(encoding="utf-8"))
copy_record("chilling", directory, record)
for name in ["Icicle", "Frost Nova", "Ice Lance", "Blizzard", "Winter's Chill"]:
    source = workspace / "icons and layouts" / "Skills" / "Icons" / "Frost Mage" / (name + ".png")
    target = project / "assets" / "ui" / "phase2" / "Frost Mage" / source.name
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, target)
    manifest["icons"][name] = {"path": "res://" + target.relative_to(project).as_posix(), "sha256": hashlib.sha256(source.read_bytes()).hexdigest()}

registry = json.loads((frost / "frost_mage_staff_animations.json").read_text(encoding="utf-8"))
for name in ["cast_enter", "cast_hold", "cast_release"]:
    action = registry["animations"][name]
    source = frost / action["sheet"]
    target = project / "assets" / "characters" / "frost_mage" / source.name
    shutil.copyfile(source, target)
    manifest["assets"][name] = {"path": "res://" + target.relative_to(project).as_posix(), "workspace_source": str(source), "sha256": hashlib.sha256(source.read_bytes()).hexdigest(), "indices": [x[0] for x in action["frames"]], "frames": len(action["frames"]), "cell": 64, "fps": action["fps"], "loop": action["loop"]}

(project / "docs" / "frost-mage-phase2-manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
print(f"Copied {len(manifest['assets'])} Frost animations and {len(manifest['icons'])} icons")
