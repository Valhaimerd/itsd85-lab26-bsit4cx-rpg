# Sprite comparison references

These documents are snapshots from `C:/Users/Valhaimerd/Desktop/resources`. The source workspace remains authoritative and contains additional linked files that are not copied here.

The Main scene compares the existing Paladin with `res://assets/monsters/leshen/RENDERED_LESHEN_IDLE.png`. Leshen has eight 192 x 248 frames, looping at 6.6666667 FPS (150 ms per frame). Both sprites use 4x scene scale and nearest filtering; the comparison camera uses 0.75x zoom. Leshen's position aligns the visible idle feet with the floor for this preview and is not a verified gameplay pivot. The approved-source sheet remains review-required; this scene does not implement enemy behavior or collision.

## Monster integration handoff

For future implementation, start with the authoritative `C:/Users/Valhaimerd/Desktop/resources/monster definitions/Monster Godot Integration Guide.md`, then follow its links to the regular forest-monster guide and the specific boss guide. It records wave spawning, selected appearance and combat activation, visuals, sound and known review limits. Copies of the shared, forest and Leshen guides are available under `monster definitions/` in this folder.

The snapshots do not include all linked artwork, design documents or audio; resolve those links in the source workspace. The forest monster art, spawn leaf and sounds have not been imported into this project. Leshen's idle comparison sprite is not an enemy, combat system or boss encounter.
