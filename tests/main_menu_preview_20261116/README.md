# Main menu and component previews

Run `preview.tscn` directly to view the animated menu shell, or `components.tscn` to compare the approved leather panel and button at different sizes and interaction states. These are standalone test scenes; the project main scene is unchanged. They read the approved artwork from absolute workspace paths and are not portable production scenes.

The menu uses the approved cloth source, including its rod and transparent lower fade. The approved Fire Mage head and `Bebu RPG` logo is displayed as the working title. The current button states use Godot styling over the approved normal artwork; the approved separate pressed source is not used because its outline differs slightly. Singleplayer, Multiplayer and Options show a preview-only message because their destination scenes do not yet exist. Quit closes the preview.

Run the menu scene with `-- --menu-smoke` to simulate pointer clicks on all four buttons and capture three desktop window sizes. Run the component scene with `-- --component-smoke` to capture the two panel sizes and the normal, pressed, focused and disabled states. The 4:3 menu letterboxes the 16:9 composition. Neither test validates physical phone touch, device safe areas, final fonts, mobile performance or real game navigation.
