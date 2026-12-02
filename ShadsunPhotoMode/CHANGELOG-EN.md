# Changelog

## 1.4.2 – December 2026
- Main window medallion enlarged (92 px), same size as in Shadsun Gold Lens and Shadsun Quest Export.
- Can be installed and updated from the Shadsun Gold Lens app (Photo Mode page), which also shows the latest photos with captions from the journal.

## 1.4.1 – December 2026
- New logo (Aurelia and Morgana, camera lens): minimap button and toggle button icon, icon in the add-on list (character selection screen), large medallion on the top-left corner of the main window (as in Gold Lens), logo in Esc > Options > AddOns. Replaces the game's spyglass icon.

## 1.4.0 – November 2026
- Every choice (main key profile, language, format, quality, edited profile, weather, rotation start and speed, over-the-shoulder side) now uses Gold Lens style dropdowns: one click to choose, current choice ticked.

## 1.3.5 – November 2026
- Cursor: the game ignores custom cursor transparency (black square), method removed. The cursor is now hidden with mouselook during photo mode (as when holding the right button); it comes back when leaving.

## 1.3.4 – November 2026
- One standard size for every tab (600 × 500), fitted to the tightened Profiles tab; journal back to 12 rows.

## 1.3.3 – November 2026
- Compact window: height fits each tab (no empty space at the bottom); journal on 10 rows.
- The large "Enable photo mode" button becomes a small icon next to "Size" (green border while active).
- Offline layout check: rendering of each tab and detection of overlaps and overflow.

## 1.3.2 – November 2026
- Cursor: blank image in the game's native format (BLP with transparency) to replace the black square.
- Window reorganised: photo mode button and state at the top; diagnostics and CVar scan in a "Diagnostics" tab (no separate window); journal export shown in that tab.
- Fixed: /spm diag and /spm scan during photo mode.

## 1.3.1 – November 2026
- Report window (CVar scan, diagnostics, export) shown in 40-line pages with "Previous" / "Next": an overlong text stayed invisible in game.
- Client "secret" values (Midnight restrictions) are skipped instead of blocking the display.

## 1.3.0 – November 2026
- Window size: "-", "+" (10 % steps, 70 to 150 %) and "100 %", saved (main and report windows).
- Look aligned with Shadsun Gold Lens: flat tabs with a gold marker.
- Journal: "Rename" button to name each place; the name shows in the list, the export and the TomTom waypoint.
- CVar scan and diagnostics: text did not show when it contained the "|" character; fixed (unlimited text, characters doubled). The number of settings found is shown below the window.

## 1.2.1 – November 2026
- Key binding buttons right-aligned: nothing overflows the window any more.
- Journal: "Delete" button on each photo; "Clear" becomes "Clear all" with a second-click confirmation (instead of Shift+click).
- General tab: main key profile explained in the window.

## 1.2.0 – November 2026
- "Take photo" key: game capture (no Print Screen, no Windows tool), then everything comes back.
- Built-in, editable profiles: Full (original behaviour, main key), Stroll, Cinema, Landscape, Custom 1 and 2, each with its own key.
- Effects: letterbox, rule-of-thirds grid (removed from the photo), maximum graphics, reduced or no weather, maximum camera distance, over-the-shoulder view, auto rotation.
- Self highlight hidden (circle, glow, icon, silhouette, outlines).
- Cursor hidden while the mouse is still (experimental).
- Automatic exit when combat starts; discreet sound.
- Four saved camera views with keys.
- Photo journal (date, zone, coordinates, character) with TomTom waypoint and export.
- Capture format and quality in the window; tabbed window.
- Key binding labels follow the add-on language.

## 1.1.0 – November 2026
- Minimap button (left click: configuration, right click: toggle) and addon compartment entry.
- Configuration window: key capture, 13 items to tick (all ticked by default), Alt+Z, minimap button, language, diagnostics and CVar scan in a copyable window.
- The name of the NPC you face no longer shows: soft targeting (SoftTargetInteract, SoftTargetFriend, SoftTargetEnemy) is turned off during photo mode, then restored.
- Item changes during photo mode apply immediately.
- Entry in Esc > Options > AddOns.
- Architecture and tests taken from Shadsun Gold Lens; 1.0.0 settings migrated automatically.

## 1.0.0 – November 2026
- First release.
