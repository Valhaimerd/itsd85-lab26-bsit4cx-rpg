# UI asset preview

Temporary isolated test scene for the approved leather panel and normal button. Run `res://tests/ui_asset_preview_20261116/preview.tscn` directly; it does not replace the project's main scene.

The test reads the approved PNGs from their absolute `C:/Users/Valhaimerd/Desktop/resources/icons and layouts/UI Assets/Shared/` paths. It is not a portable asset import or production UI. Provisional atlas regions exclude large transparent margins and tiny-alpha fringe pixels without modifying the source files. The held-button dark tint and nine-patch margins are test-only, not approved artwork.

In the initial Godot 4.7.2 test at 1280 × 720, both buttons responded to simulated mouse input; that initial scene did not test focus or disabled states.

## State and size preview

Run `res://tests/ui_asset_preview_20261116/states_preview.tscn` to see two panel sizes and normal, pressed, focused and disabled button appearances. The displayed pressed example is a latched toggle for inspection; the normal button is momentary. Pressed, focus and disabled styles are generated in Godot from the approved normal source and remain provisional. This scene also reads the source files by absolute path and is not production integration.

Godot 4.7.2 automated preview checks at 960 × 540, 1280 × 720 and 1600 × 900 exercised mouse press/release, focused keyboard activation and disabled-button input. Screenshots are saved as `states_<width>x<height>.png`. All three sizes use the same 16:9 aspect ratio; no physical phone, touch, final font or alternate-aspect-ratio test was performed.
