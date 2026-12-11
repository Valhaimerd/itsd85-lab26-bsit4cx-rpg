# Dark Bebu RPG – ITSD 85 Lab 26

**Team RPG** · Emmanuel B. Magdaraog, Student · BSIT 4Cx · Android  
College of Information Science and Computing, Central Mindanao University

## About the game

Enter Ancient Forest alone or with a party. Choose one of eight classes, survive timed waves, and defeat Leshen. Each available tier changes the enemy roster, lighting, and boss strength.

![Dark Bebu RPG title screen](docs/screenshots/menu.png)
![Class selection in the Godot project](docs/screenshots/classes.png)

## How to play

Choose Singleplayer, select Ancient Forest and an unlocked scenario, then choose a class and ready up. Use the touch movement, jump, attack, and class-skill controls. Clear the final wave and boss before the timer expires. Clearing Dim unlocks Dark. Clearing Dark unlocks Pitch Black. The game stores the highest cleared tier on the eligible device. The current campaign offers three independently selectable scenarios. The lab target is five.

## Offline and online modes

Play solo for a local encounter. For cooperative multiplayer, put matching builds on the same Wi-Fi or hotspot. One player hosts a party. Guests choose the discovered room or manually enter the host’s local IPv4 address. Up to four players can join. The host selects the scenario, resolves the encounter, and saves the unlock. Each player chooses and readies a class.

## How to build

Install Godot 4.7.2.stable with matching export templates. Open [project.godot](project.godot), wait for import, then press F5. For Android, configure the JDK and Android SDK in the editor, install the Android build template in the project, and export a debug APK using the Android preset. The tested development configuration uses Temurin JDK 21, Android SDK 36, and build tools 36.1.0. Select your own output path. [Testing and release guide](docs/testing-and-release.md)

## Download

The [Lab 26 v1.0 release](https://github.com/Valhaimerd/itsd85-lab26-bsit4cx-rpg/releases/tag/v1.0) contains the ARM64 Android debug APK and paper. The lab tag identifies the submitted snapshot. The APK’s internal version is 1.0.1, version code 3.

## Playtest results

No external players or physical-phone test results were available. There are no survey scores or participant-driven fixes. The Windows progression and LAN session fixtures passed on December 11, 2026. The [paper](docs/paper.pdf) contains the reproducible findings, study protocol, player questionnaire, and two-device matrix. [Playtest materials](docs/playtest/README.md)

## Credits

See the [credits and asset provenance](docs/CREDITS.md).

## Paper

[Download the printable IEEE paper and appendices](docs/paper.pdf) · [One-page game design document](docs/GDD.md)

## Verify changes

From the project root, run the project verification script in PowerShell 7. Supply your own Godot console executable path.

```powershell
./tools/verify-project.ps1 -Suite Smoke -Godot 'C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe'
```

Run the Gameplay or Lan suite for changes affecting those systems. [Architecture and file map](docs/architecture.md) · [Content onboarding](docs/content-onboarding.md) · [Project instructions](AGENTS.md)

