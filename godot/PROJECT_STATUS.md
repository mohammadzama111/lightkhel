# PROJECT_STATUS — LightKhel (Godot 4.7)

Master brief: `MASTER_GAME_SPEC.md` (the user's 21-section specification, 911 lines).
This file is the honest state of the project against that spec.

**Current phase:** Phase 2 complete for Solo / Practice / Classic 3D / Camera / Time Attack / Team.
Progression screens wired to real save data. LAN (Phase 5) still a stub. No APK built this run.
**Engine:** Godot 4.7 stable, Compatibility renderer (OpenGL ES 3), landscape, 1280x720 design canvas.
**Package:** `com.zamacity.lightkhel`, latest build **0.1.14 (versionCode 15), armv7 only**.

## 0.1.14 APK — built 2027-01-02, not yet run on a phone

| Check | Result |
| --- | --- |
| File | `lightkhel-0.1.14-armv7.apk`, 29,454,336 bytes |
| sha256 | `7b6c5e6bbacb923fbae6bc2827d56094de135fcda21840cbb876773658355f28` |
| ABI | one native dir only: `lib/armeabi-v7a/` (no arm64, no x86) |
| Signature | `CN=LightKhel Dev, O=LightKhel, C=IN`, SHA-256 `7c7cc9cf3e46ce5177ed347a2d54bf2079496ced3154e66a25b327f9b4826477` — the same key as the installed 0.1.13, so it updates in place |
| version | versionCode 15, versionName 0.1.14, minSdk 24, label LightKhel |
| Toolchain | Godot 4.7 + export templates 4.7.stable, build-tools 34.0.0, platform-tools 37.0.3, JDK 11 (`/workspace/android-sdk`) |

Build command: `GODOT=/workspace/tools-bin/Godot_v4.7-stable_linux.x86_64 LIGHTKHEL_KEYSTORE=/workspace/lightkhel-keys/dev-7c7cc9cf.keystore LIGHTKHEL_KEY_ALIAS=lightkhel LIGHTKHEL_KEY_PASS=$(cat /workspace/lightkhel-keys/dev-7c7cc9cf.pass) bash dev/build_apk.sh`

Not verified: install on the Infinix Smart 9 HD, first frame, touch feel, drag-look feel, camera permission, frame rate.

## 2027-01-02 run — what changed and what was checked by running it

| Change | Evidence |
| --- | --- |
| Drone HP bug fixed: drones carried a 100-point damage pool but the hit code took one point per tag, so a drone needed 100 taps and waves never advanced | `SELFTEST drone_hp_before=1 drone_hp_after=-1 score=30 ammo=29 alive=false` |
| Shielded target: `set_meta(name, null)` (which deletes the meta in Godot 4) raised "no meta with key shield_node" errors; replaced with `remove_meta` after the shell breaks | no errors on a tag run |
| Practice and Time Attack are now menu modes, not hidden flags. Main menu shows six mode cards: Solo, Practice, Classic 3D, Camera, Time Attack, Team | `lk/menu4.png`; practice HUD `PRACTICE · 297s` with tutorial 1/5, time attack HUD `TIME ATTACK · 57s`, team HUD `YOU 0 · RIVALS 0 · 87s` |
| Arena starts each mode with its own key and duration (practice 300 s, team 90 s, time attack 60 s) | same stills |
| Results "Play again" mapped each mode to a real route (practice/time attack/team/camera used to request scenes that do not exist) | `results_screen.gd::_route_for` |
| Results screen rebuilt as two columns of compact tiles, eight stats including best score | `lk/results2.png` |
| `--pause-test` now quits after printing instead of hanging the harness | `PAUSE_TEST overlay=true paused=true resumed=true` |
| Save round-trip after a real match: match counted, coins banked, history written, version 1 | `save.json` after `--match-seconds=3` |

Button audit (dev `--buttons-test`) on every screen: main menu 19 buttons, settings 16, mod lab 13,
loadout 7, lan 3, profile 3, rewards 2, results 2, missions/gallery/leaderboard/how-to-play/credits 1 each.
Every screen reported `too_small=0 unwired=0 overlap=0 gap=0 inside_panel=0`.

Self-tests: `TUT_TEST pass=5/5 replay_button=true saved=true`, `PAUSE_TEST` true/true/true,
`SELFTEST` kills a drone in one tag for 30 points, `WAVE_START wave=1 targets=7`,
`MATCH_END score=0 tags=0 shots=0 accuracy=0.00 combo=0 xp=0 coins=15` (headless, no input).

### Still open

- **No APK built this run.** This box has Godot 4.7 but no Android export templates, no Android SDK
  (build-tools/platform-tools) and JDK 11 only. A release APK needs those plus the project keystore.
- **Signing:** the installed 0.1.13 was signed with the project key (backed up on Drive per the
  2026-12-27 report). Without that keystore a build is debug-signed and cannot update over it.
- Nothing here has run on a phone: touch feel, gyro, camera permission, frame rate on the
  Infinix Smart 9 HD are all unverified. Camera Mode still shows its fallback panel on this box
  because there is no camera.
- LAN (Phase 5) is a stub screen; spec says it comes last.
- Missions/gallery/leaderboard/how-to-play/credits are read-only lists with a back button.

 (0.1.4)

Verified by running, not by inspection:

| Area | State | Evidence |
| --- | --- | --- |
| Solo / Practice / Classic 3D | Playable | 18 routes boot clean on the packed release build (`ROUTES_ERRORS=0`) |
| Practice tutorial | Done | 5 steps advance on real actions; `TUT_TEST pass=5/5 replay_button=true saved=true` |
| Camera mode + permission fallback | Done | fallback panel with RETRY / PLAY CLASSIC 3D; `CameraServer.set_monitoring_feeds(true)` now called |
| Loadout affects the match | Done | `LOADOUT_TEST ... pass=true`, and an in-match still with no override shows amber theme + brackets reticle |
| Upgrade purchases saved | Done | `UPG_TEST slot=2 before=1 saved=3 restored=3 pass=true` |
| Rewards banked | Done | results were shown but never saved; `end_match` now banks coins/XP — `SAVE coins=15 matches=1` |
| Mission conditions | Partly | round counters written at `end_match`; `practice_rounds` confirmed in `save.json` |
| Settings | Wired and saved | `SETTINGS_TEST bus_muted=true bus_db=-9.12 disk_master=0.35 disk_render_scale=0.70 disk_gyro=true` |
| Pause menu | Done | RESUME / SETTINGS / MAIN MENU, tree paused; `PAUSE_TEST overlay=true paused=true resumed=true` |
| Audio | Ambient loop, wave cue, tag confirm, UI click/toggle wired | `AUDIO_TEST buses=["Master","Music","SFX"] music_playing=true music_loop=true music_len=16.00` |
| Gallery | Device + drone previews, target list, cosmetics state | still `lk-gallery.png` |
| Touch targets | Every button at least 96x88 canvas units (48dp on a 720p phone) | `BUTTONS_TEST` on every screen: `too_small=0 unwired=0` |
| Button icons | 26 in-repo SVG icons, icon + label on every button | menu / settings / gallery stills |
| Team mode | You plus a bot ally against rival bots, team score and timer | `TEAM_END you=10 rivals=25 winner=rivals` from a 14 s round |
| LAN (Phase 5) | ENet host/join with 4-digit room code, UDP discovery and manual IP fallback | two-process test: host `code=1234`, client `client_connected state=connected`, host `peer_connected players=2` |

Not verified anywhere yet: anything that needs the phone itself (touch feel, frame rate,
gyro behaviour, speaker output). No APK in this project has been launched on a device or an
emulator by the build agent; those checks belong to the device test.


## Phase map

### Phase 1 — Foundation

| Item | State | Notes |
| --- | --- | --- |
| Godot project, Compatibility renderer, landscape | Done | `project.godot` |
| Boot scene + scene router | Done | `scenes/boot/boot.tscn`, `scripts/autoload/scene_router.gd` (route table, back stack, duplicate-transition guard) |
| Settings manager | Done | `scripts/autoload/settings_manager.gd` — defaults, validation, immediate apply, saved |
| Save manager | Done | `scripts/autoload/save_manager.gd` — versioned `user://save.json`, backup copy, corrupt-file recovery, reset |
| Profile manager | Done | `scripts/autoload/profile_manager.gd` — name, XP, level, coins, unlocks, loadout, best scores, history |
| Audio manager | Done | `scripts/autoload/audio_manager.gd` — Master/Music/SFX buses, UI click, volume from settings |
| Performance manager | Done | `scripts/autoload/performance_manager.gd` — preset detect + apply render scale/shadows/particles |
| Network manager | Skeleton | `scripts/autoload/network_manager.gd` — reports LAN as not implemented; no fake connections |
| Game manager | Done | `scripts/autoload/game_manager.gd` — mode, match start/end, result recording |
| Original UI theme | Done | `scripts/ui/ui_theme.gd` (LKUI) + `assets/theme/lk_theme.tres` + Barlow fonts with OFL |
| Menu screens with real navigation | Done | main menu, settings, profile, missions, rewards, loadout, gallery, upgrade lab, leaderboard, how to play, credits, LAN, exit |
| Android Back / cancel | Done | `LKScreen._unhandled_input` → `SceneRouter.back()` |
| Duplicate tap guard | Done | `SceneRouter` refuses a transition while one is in flight |
| Data-driven content | Done | `data/targets.json`, `data/missions.json`, `data/cosmetics.json`, `data/progression.json` |
| Android debug export | Not done in this stage | export preset + `dev/build_apk.sh` exist; no APK built (user asked to wait) |

**Exit criteria check:** app launches (boot → menu), every menu entry opens a real screen,
settings persist, profile persists, exit confirms first. Android export still to be run.

### Phase 2 — Core solo gameplay

| Item | State | Notes |
| --- | --- | --- |
| Match controller | Done | `scripts/gameplay/match_controller.gd` — timer, score, shots, tags, accuracy, combo, points from `data/targets.json`, result dict (score/accuracy/xp/coins) saved via `GameManager` → `ProfileManager` |
| Results screen | Done | `scenes/ui/results.tscn` — score, tags, shots, accuracy, best combo, XP, coins, Play again, Main menu |
| Tag device model | Redone | `assets/models/emitter.glb` v2 — compact white shell head, mint lens ring, teal body, scanner grip; no firearm silhouette |


| Item | State | Notes |
| --- | --- | --- |
| Classic 3D arena | Partly | `scenes/gameplay/classic_arena.tscn` — arena, crates, waves, drone targets, TAG action, score, ammo/energy, hit FX, floor gradient shader |
| Touch look controls | Partly | drag-look exists in Camera Mode; arena still uses the old camera rig — needs the unified player controller |
| Target spawning / pooling | Partly | wave respawn works; no pool yet, targets are drones only (orbs not implemented) |
| Score / timer / energy / results | Partly | score + ammo work; match timer, accuracy, results screen not built |
| Practice tutorial | Not started | route exists (`practice` → arena), tutorial not built |

### Phase 3 — Camera Mode

| Item | State | Notes |
| --- | --- | --- |
| Camera permission flow | Built, unverified on device | `CameraServer` + `CameraTexture` + `OS.request_permissions()` |
| Live preview | Built, unverified on device | Cannot be tested on this Linux box — no camera |
| Targets over preview | Done (drones, screen-space) | Not world-locked; documented as camera-assisted play |
| Denial / unavailable fallback | Partly | Classic 3D is a separate route; Camera Mode itself needs an explicit fallback prompt |
| Camera stops on exit | Partly | feed object is not explicitly deactivated on scene exit yet |

### Phase 4 — Content and progression

Gallery, loadout, missions, rewards, profile and leaderboard screens exist and read/write real
save data. Missing: original orb targets, cosmetic skins on the actual device model, achievements.

### Phase 5 — LAN multiplayer

Not started. `NetworkManager` reports it as unavailable; the LAN screen says so instead of faking
a lobby. ENet host/client, discovery, lobby, host-authoritative scoring all still to build.

### Phase 6 — Optimization and Android builds

Partly: presets, render scale and FPS limit are wired. ARMv7/ARM64 export presets exist and the
pipeline builds a universal APK (validated earlier: 52.6 MB, both ABIs, signed with the project
keystore). No device testing has happened; nothing here is claimed to run on the phone.

### Phase 7 — Release readiness

Not started.

## Tests run (this stage)

- `godot --headless --import` — no script errors.
- Boot run (`--quit-after 150`) — autoloads initialise, `PERF device=Linux preset=medium`, no errors.
- Each menu scene launched standalone with `--quit-after 40`: settings, profile, missions, gallery,
  loadout, leaderboard, rewards, how_to_play, credits, lan_menu, upgrade_lab — no script errors.
- Stills rendered: main menu, settings, missions, loadout.

## Known gaps and bugs

- The tag device model is still the earlier chunky blaster. The spec (and the user) call for a
  friendly energy emitter: no firearm silhouette, rounded body, glowing lens. Model rebuild pending.
- Menu card art: the three cards use drone / crossed blasters / masks; card art must follow the
  new mode set (Solo, Classic 3D, Camera Mode).
- Arena HUD still uses the old simple layout; the spec HUD (reticle, energy, timer, wave) is only
  in Camera Mode.
- LAN: nothing implemented, clearly labelled.
- No APK built since the pivot; nothing device-tested.

## Exact next steps

1. Rebuild the tag device in Blender as an energy emitter and swap it into arena + Camera Mode.
2. Unified player controller (touch look + optional gyro) shared by Classic 3D and Camera Mode.
3. Targets from `data/targets.json`: orbs, moving orbs, shielded targets, boss drone; pooling.
4. Match controller: timer, accuracy, combo, results screen, XP/coins on finish.
5. Practice tutorial; then Phase 4 content, then Phase 5 LAN, then device builds.
