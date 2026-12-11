# Dark Bebu RPG

Dark Bebu RPG is a Godot 4.7.2 Compatibility project. Ancient Forest runs in solo play and in host-authoritative LAN play over the same Wi-Fi or hotspot.

## Run the game

1. Install Godot **4.7.2.stable** and open [project.godot](project.godot).
2. Let the editor import the project, then press **F6** from [Main.tscn](scenes/Main.tscn) or **F5** from any scene.
3. Start **Singleplayer**, open **Ancient Forest**, and ready a class. To test multiplayer, host a LAN room and join from another instance.

The project includes the selected runtime assets. The companion resources workspace contains source art, approvals and design records. [Content onboarding](docs/content-onboarding.md)

## Verify changes

Run from the project root with PowerShell 7. Use the console executable on Windows.

```powershell
./tools/verify-project.ps1 -Suite Smoke -Godot 'C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe'
```

Run `Gameplay` for combat, navigation or stage changes and `Lan` for room, character handoff or host/guest changes. [Testing and release](docs/testing-and-release.md)

[Architecture and file map](docs/architecture.md) · [Project instructions](AGENTS.md)
