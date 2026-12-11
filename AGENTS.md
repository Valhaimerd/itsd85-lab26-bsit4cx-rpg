# Project instructions

This is the Dark Bebu RPG Godot runtime. The companion asset workspace is at C:/Users/Valhaimerd/Desktop/resources and contains source art, approvals, and integration records.

## Before editing

1. Open [Architecture and file map](docs/architecture.md). Find the owner for the requested change and trace its live entry scene, script, and data. Reuse the owning catalog, controller, or UI component when it already covers the responsibility.
2. Check callers before moving or renaming a file. Search scenes, scripts, manifests, exports, and fixtures for both its path and Godot UID. Some live controllers and scenes carry a QA suffix. Follow the registered paths and runtime callers. Before moving scene files on disk, close every affected scene tab in Godot and verify the old paths are absent from the open tabs.
3. Preserve existing class and species IDs, LAN authority, and save formats unless the task requires a compatibility change. Keep scope local and update the owner map when a responsibility moves or a new runtime entry point is added.
4. Run the closest fixture and the relevant suite from [Testing and release](docs/testing-and-release.md). Record actual failures and any unverified behavior.

## Component migration record

The [component migration record](docs/superpowers/plans/2026-12-06-component-folders-and-shared-character-picker.md#resume-the-approved-migration) contains the verified changes, checks, and rollback snapshots. Use the [architecture map](docs/architecture.md) to route current edits and [content onboarding](docs/content-onboarding.md) to register a new class, monster, or stage.

## Choose the right reference

- For new classes, skills, monsters, navigation profiles, biomes, or approved asset changes, follow [Content onboarding](docs/content-onboarding.md). Put runtime data and resource paths in the owning catalog or manifest.
- For sprite or effect integration, read the companion [AGENTS.md](C:/Users/Valhaimerd/Desktop/resources/AGENTS.md) and its relevant class or monster guide first. Resolve its character definitions and monster definitions paths inside the companion workspace.
- Use the current runtime code and active manifests to confirm behavior. Dated plans in docs/superpowers/ supply design history.
- Keep editor caches, generated Android output, temporary logs, and retired or superseded files outside authored runtime changes. Record recoverable retirements and keep their archive outside the Godot import tree.
