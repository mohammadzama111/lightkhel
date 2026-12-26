# PROJECT_STATUS — LightTag Lite (Godot 4.7.2)

Master brief: `MASTER_GAME_SPEC.md` (the user's 21-section specification). This file is the
honest state of the project against that spec. It is updated at the end of every stage.

**Current phase:** Phase 1 — Foundation (in progress)
**Engine:** Godot 4.7.2 stable, Compatibility renderer (OpenGL ES 3), landscape, 1280x720 design canvas with `canvas_items` stretch and `expand` aspect.
**Package:** `com.zamacity.lightkhel`, versionName `1.0.0-dev`
**Repo:** github.com/mohammadzama111/lightkhel, subfolder `godot/`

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
