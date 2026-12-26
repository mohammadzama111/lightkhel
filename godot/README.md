# LightTag Lite (working title) — Godot 4.7.2

Native Android light-tag game, built for entry-level 32-bit phones. Original assets only:
every model, shader, sound and UI element in this project was made for it. See
`ASSET_LICENSES.md`.

The master brief is the user's 21-section specification (`MASTER_GAME_SPEC.md`).
Live state against that brief: `PROJECT_STATUS.md`.

## Run it

```bash
godot --path godot                       # boots to the menu
godot --path godot -- --route=settings   # jump straight to a screen (dev helper)
godot --path godot -- --arena            # jump into the arena (dev helper)
godot --path godot scenes/menus/main_menu.tscn -- --shot=/tmp/menu.png   # still + quit
```

## Layout

```
scenes/boot/          boot scene (loads save + settings, then the menu)
scenes/menus/         main menu, settings, profile, missions, rewards, loadout,
                      gallery, upgrade_lab, leaderboard, how_to_play, credits
scenes/gameplay/      classic_arena (camera-free), camera_mode (live preview)
scenes/multiplayer/   lan_menu (Phase 5, clearly labelled as not implemented)
scripts/autoload/     save, settings, profile, audio, performance, game, network, router
scripts/ui/           screen frame, settings/profile/… screens, LKUI theme, upgrade lab
scripts/gameplay/     arena and camera-mode logic
data/                 targets.json, missions.json, cosmetics.json, progression.json
dev/build_apk.sh      Android export (keystore injected from env into a temp copy)
```

## Export (Android)

```bash
export LIGHTKHEL_KEYSTORE=/path/release.keystore LIGHTKHEL_KEY_ALIAS=lightkhel \
       LIGHTKHEL_KEY_PASS=... GODOT=/path/godot
dev/build_apk.sh
```

The keystore and its password are never committed. The script copies the project to a temp
directory, fills the signing fields there, exports, and deletes the temp copy.

## Version

Current: `0.1.4` (versionCode 5), package `com.zamacity.lightkhel`, ARMv7 + ARM64, Compatibility renderer.

## Run it

```
godot --path .                        # normal boot
godot --path . -- --route=classic_arena
godot --path . scenes/gameplay/classic_arena.tscn -- --arena [--practice] [--wave=3]
godot --path . scenes/gameplay/camera_mode.tscn -- [--no-camera]
```

Self-tests that print a pass line: `--tut-test` (practice tutorial), `--pause-test` (pause menu),
`--spawn-test` (target spawn distances), `--set-test` (settings round-trip, run on the settings scene),
`--lo-test` (loadout save, run on the loadout scene), `--upg-test` (upgrade levels, run on the upgrade lab),
`--selftest` (arena tag check).


Dev audit flags: `--buttons-test` audits the current screen, `--audit-name=<screen>` labels the row, `--audit-open=pause|tutorial` opens those overlays in the arena so the audit can measure them.
