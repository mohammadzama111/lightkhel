# LIGHTTAG LITE

## Complete Game Design, Technical Architecture & Implementation Specification

**Document type:** Master specification for an AI coding agent / Godot
developer\
**Target:** Native Android game, optimized for low-end devices\
**Engine:** Godot 4.x + GDScript\
**Project status:** Build specification --- not a finished game or APK\
**Working title:** LightTag Lite (name can be changed)

------------------------------------------------------------------------

# 0. Instructions to the coding agent

Build a complete, original, native Android game based on this
specification. Do not stop after creating a menu mock-up. Every visible
button must perform its stated action, every menu route must work, and
every game mode must have a playable implementation.

Work in small, testable stages. After each stage: 1. Run the project and
check the Output/debugger for errors. 2. Test the feature in the Godot
editor. 3. Test on an Android device or emulator where possible. 4.
Update `PROJECT_STATUS.md` with completed, incomplete, and blocked
items. 5. Never mark a feature complete merely because its screen or
button exists.

If a requested feature cannot be implemented reliably on the target
hardware, implement a graceful fallback and document the limitation. Do
not silently substitute a non-working placeholder.

Create all source files, scenes, project settings, data files, original
UI assets, and Android export presets required for a reproducible build.
Include a README with exact setup, export, and testing instructions.

## Originality and intellectual property

This project may use the broad genre concept of a first-person,
camera-assisted light-tag game, but it must be an original game. Do not
copy another game's source code, logo, title, exact menu artwork,
character designs, maps, sound recordings, animations, or other
protected assets. Do not extract assets from an installed APK. Use
original assets or assets whose licenses explicitly permit the intended
use. Record asset names, source URLs, creators, and license terms in
`ASSET_LICENSES.md`.

The game is a non-violent, age-appropriate light-tag competition.
Players score by tagging fictional floating targets, training drones,
and energy orbs. Do not include real-world weapon use, realistic firearm
models, gore, or instructions for harming people.

------------------------------------------------------------------------

# 1. Product vision

Create a lightweight first-person 3D game with an optional live-camera
background, virtual floating targets, solo challenges, and offline local
Wi-Fi multiplayer.

The game must: - Run as a native Android application. - Include a 32-bit
ARMv7 build target (`armeabi-v7a`) and a separate 64-bit ARM build
target (`arm64-v8a`) where supported by the chosen Godot release and
Android toolchain. - Work without internet for solo gameplay and LAN
multiplayer. - Use local Wi-Fi or a phone hotspot for nearby
multiplayer. - Provide a camera-free Classic Mode when camera access or
AR-like presentation is unavailable. - Be designed for low-memory,
entry-level Android phones. - Prefer stable frame pacing and responsive
controls over expensive visual effects.

**Important device validation:** Do not assume the phone's Android app
ABI from the user's statement alone. On the actual phone, verify Android
version, supported ABI, RAM, GPU/OpenGL ES support, and available
storage. Build and test the ARMv7 APK on the target device. A 32-bit APK
cannot run if the phone's Android system does not support that ABI.

## Initial performance targets

These are engineering targets, not guaranteed results until tested: -
Target frame rate: 30 FPS. - Optional 60 FPS setting only on devices
that sustain it. - Low graphics preset as the default on low-end
hardware. - Initial LAN room size: 2--4 players. - Keep the base game
small; aim for a compact APK and avoid bundling unnecessary
high-resolution assets. - Measure actual APK size, RAM use, loading
time, heat, and frame rate on target devices.

------------------------------------------------------------------------

# 2. Game identity and core loop

**Genre:** First-person 3D light-tag / arcade target challenge\
**Camera:** First-person view\
**Orientation:** Landscape\
**Rendering:** Godot Compatibility renderer (OpenGL ES 3), subject to
device testing\
**Controls:** Touch-first; optional gyroscope look control\
**Modes:** Solo, Practice, Classic 3D, Camera Mode, LAN Multiplayer\
**Progression:** XP, levels, cosmetic unlocks, missions, achievements

## Core gameplay loop

1.  Open the game.
2.  Load local profile and settings.
3.  Choose a mode.
4.  Choose a visual loadout.
5.  Complete a short tutorial or enter the match.
6.  Find and tag fictional floating targets.
7.  Earn points and XP.
8.  View results and rewards.
9.  Save progress locally.
10. Return to the menu or start another match.

## Core interaction

The player points the on-screen reticle toward a fictional target and
taps the Light Tag action button. The game checks whether the target is
within the allowed aim angle and range, applies a cooldown/energy rule,
plays a visual and audio response, and awards points. The system must
not require aiming at real people.

------------------------------------------------------------------------

# 3. Main menu and navigation

Create an original futuristic menu with a dark, clean background,
restrained neon accents, readable text, and lightweight animation. Do
not use a continuously rendered heavy 3D scene behind the menu; use a
static background with a subtle shader or low-cost animation.

## Main menu entries

1.  Play
2.  Solo Mode
3.  Practice
4.  Camera Mode
5.  Classic 3D Mode
6.  LAN Multiplayer
7.  Loadout
8.  Robot Gallery
9.  Upgrade Lab
10. Missions
11. Daily Rewards
12. Player Profile
13. Leaderboard (local placeholder when offline; online service only if
    separately implemented)
14. Settings
15. How to Play
16. Credits / Licenses
17. Exit

All menu items must navigate to a real screen or perform a real action.
If a feature depends on an online backend that is not included, label it
clearly as unavailable/offline rather than presenting fake data.

## Menu behavior

-   Support Android Back navigation.
-   Ask for confirmation before exiting during a match.
-   Pause the game when appropriate if the app loses focus.
-   Restore the correct screen after returning from Android permission
    dialogs.
-   Provide loading indicators for operations that take noticeable time.
-   Prevent repeated taps from starting duplicate scenes or matches.

------------------------------------------------------------------------

# 4. Game modes

## 4.1 Solo Mode

-   Single-player offline mode.
-   Spawn waves of fictional floating targets and training drones.
-   Difficulty increases gradually.
-   Include a pause menu and results screen.
-   Save score, XP, and mission progress locally.

## 4.2 Practice Mode

-   No match pressure.
-   Teach looking, reticle placement, tapping, energy recharge, and
    pause controls.
-   Include a guided tutorial with optional replay.
-   Provide a simple practice score.

## 4.3 Classic 3D Mode

-   Camera-free mode with a lightweight fictional arena.
-   Must work when camera permission is denied or camera hardware is
    unavailable.
-   This is the universal fallback mode and must remain fully playable.

## 4.4 Camera Mode

-   Show the phone's live rear-camera preview as the background.
-   Draw virtual targets and UI over the preview.
-   Provide an obvious Camera Mode indicator and a privacy explanation.
-   Ask for camera permission only when the player chooses this mode.
-   If permission is denied, offer Classic 3D Mode without blocking the
    game.
-   Do not upload, record, or store camera frames.
-   Stop the camera when leaving the mode, pausing where appropriate, or
    closing the app.
-   Handle camera unavailable, camera busy, permission denied, and
    initialization failure gracefully.

**AR limitation:** A camera background with screen-space targets is
camera-assisted gameplay, not full spatial AR. Accurate anchoring of
objects to real rooms requires tracking support and device capability.
Do not promise world-locked AR on unsupported phones. Add advanced AR
tracking only as an optional later feature after verifying compatible
devices and plugin support.

## 4.5 Time Challenge

-   A short timed round.
-   Award points for correctly tagging targets.
-   End the match when the timer reaches zero.
-   Store best local score.

## 4.6 Team Mode

-   Two teams compete to collect points from fictional targets.
-   Team assignment occurs in the LAN lobby.
-   Show team score and match timer.
-   Keep the initial implementation simple and reliable.

## 4.7 LAN Multiplayer

-   Offline local-network play over the same Wi-Fi network or phone
    hotspot.
-   No internet account or external server required.
-   Initial supported room size: 2--4 players.
-   One device hosts; other devices join.
-   Provide automatic local room discovery and manual IP fallback.
-   If local discovery is blocked by Android/network restrictions,
    manual IP entry must still be available.

------------------------------------------------------------------------

# 5. Controls and HUD

## Touch controls

-   Drag on the right side of the screen to look around.
-   Optional left-side virtual movement control in Classic 3D arena.
-   Large Light Tag action button.
-   Energy/recharge button.
-   Pause button.
-   Optional sensitivity slider.
-   Optional gyroscope look toggle, if supported.

## Gyroscope behavior

-   Disabled by default until calibrated or enabled by the user.
-   Provide sensitivity and inversion settings.
-   If the sensor is missing or unavailable, use touch controls.
-   Never make gyroscope mandatory.

## HUD elements

-   Center reticle.
-   Score.
-   XP or progress indicator where relevant.
-   Energy meter.
-   Match timer.
-   Current wave/round.
-   Target direction indicator where useful.
-   Light Tag action button.
-   Recharge button.
-   Pause button.
-   Connection indicator in LAN matches.
-   Team score in Team Mode.

HUD must be readable on small screens. Provide safe margins for notches
and Android navigation areas. Allow button size and HUD position
adjustments if practical.

------------------------------------------------------------------------

# 6. Targets, robots, items, and progression

Use original stylized low-poly fictional assets.

## Target types

-   Basic floating energy orb.
-   Moving energy orb.
-   Bonus orb.
-   Shielded training target.
-   Slow training drone.
-   Fast training drone.
-   Boss-sized training drone with a simple multi-stage score challenge.

These are game targets, not real-world threats. Use friendly, playful
visual language.

## Robot Gallery

-   Display unlocked and locked training robots.
-   Show name, description, rarity category if desired, and unlock
    condition.
-   Use cosmetic differences only in the first version.
-   Avoid pay-to-win upgrades.

## Loadout

-   Select a visual Light Tag device skin.
-   Select reticle style.
-   Select color theme.
-   Select optional visual effect.
-   Loadout must not change real-world weapon capability or represent
    realistic firearms.

## Upgrade Lab

-   Cosmetic-only upgrades initially: colors, trails, UI themes, target
    effects.
-   Clearly show unlock cost and current balance.
-   Confirm before spending in-game coins.
-   No real-money purchases in the initial release.

## Player progression

-   Local player name.
-   Player level.
-   XP.
-   Coins earned through play.
-   Mission completion.
-   Achievements.
-   Cosmetic unlocks.
-   Best scores.
-   Local match history.

## Missions

Examples: - Complete one practice round. - Tag a set number of floating
targets. - Finish a time challenge. - Play a LAN match. - Earn a target
score. - Complete a round without missing a target.

Mission requirements and rewards must be stored in data files so they
can be adjusted without rewriting gameplay code.

------------------------------------------------------------------------

# 7. Match rules and scoring

Create a data-driven scoring system. Initial suggested rules: - Basic
target: 10 points. - Moving target: 15 points. - Bonus target: 25
points. - Combo bonus for consecutive accurate tags. - Misses do not
award points. - Energy/cooldown prevents repeated tapping from
generating unlimited score. - Match timer and difficulty are
configurable.

These values are starting defaults and should be balanced through
testing.

## Results screen

Show: - Player name. - Score. - Accuracy percentage. - Targets tagged. -
Combo best. - XP earned. - Coins earned. - Mission progress. - New
unlocks. - Play Again. - Main Menu.

In multiplayer, show all players' scores and team totals. Validate
authoritative score events on the host to reduce trivial client-side
score manipulation.

------------------------------------------------------------------------

# 8. Animation and visual effects

Implement lightweight animations: - Splash logo reveal. - Menu button
hover/press feedback. - Menu background pulse. - Target idle/floating
animation. - Target movement. - Target tag confirmation. - Energy
recharge. - Training drone arrival. - Boss challenge introduction. -
Level-up notification. - Reward reveal. - Results panel transition. -
Simple victory/round-complete animation.

## Performance rules

-   Prefer baked/simple animation over real-time simulation.
-   Use small particle counts.
-   Avoid large transparent overdraw.
-   Avoid expensive full-screen post-processing.
-   Disable or simplify effects on Low preset.
-   Pool frequently spawned targets/effects.
-   Avoid creating and destroying many nodes every frame.
-   Do not run expensive animation or AI when objects are off-screen.

------------------------------------------------------------------------

# 9. Audio system

Use original audio or assets with a license permitting the intended use.
Maintain an asset license record.

Required sound categories: - Menu music. - Button click. - UI
confirm/back. - Target spawn. - Target tag confirmation. - Energy
recharge. - Countdown. - Round complete. - Level-up. - Reward unlock. -
LAN player joined/left. - Connection lost/reconnected.

Settings: - Master volume. - Music volume. - Sound effects volume. -
Mute toggle. - Optional vibration toggle.

Compress audio appropriately. Avoid loading every sound into memory if
it is not needed. Stop menu music or transition it cleanly when entering
a match.

------------------------------------------------------------------------

# 10. LAN Wi-Fi multiplayer --- detailed specification

## Network design

Use Godot's high-level multiplayer API with ENet for local network
sessions, subject to the selected Godot version's Android support and
testing. Use a host-authoritative model for match state and scoring. Do
not assume internet connectivity.

## User flow: Create Room

1.  Player selects LAN Multiplayer.

1.  Player selects LAN Multiplayer.
2.  Player selects Create Room.
3.  Game requests/initializes local network access as required by the
    Android version.
4.  Host enters a room name and selects a mode.
5.  Host starts local discovery/listening.
6.  Lobby displays room name, host, player list, and room status.
7.  Host can start once the minimum player requirement is met.

## User flow: Join Room

1.  Player selects Scan Local Rooms.
2.  Game searches for rooms on the current local network.
3.  Player selects a discovered room.
4.  If discovery does not work, player selects Join Using IP.
5.  Player enters the host's local IP and port.
6.  Game connects and enters the lobby.
7.  Player chooses a display name and marks Ready.

## LAN lobby

Display: - Room name. - Host indicator. - Player list. - Connection
state. - Ready / Not Ready. - Selected mode. - Team assignment if
applicable. - Start Match (host only). - Leave Room.

## Match synchronization

Synchronize only necessary data: - Player identity and connection
status. - Player look direction and relevant movement state. - Match
start/end state. - Target spawn IDs and target state. - Valid tag
events. - Score and team score. - Timer or authoritative match tick. -
Round and results state.

Use a controlled update rate. Do not send large assets or camera frames
over the network. Each device loads the same local game assets.

## Reliability

-   Handle host disconnect.
-   Handle client disconnect.
-   Show connection lost message.
-   Provide retry/rejoin where possible.
-   Prevent a disconnected player from blocking the match indefinitely.
-   Add timeouts and clear error messages.
-   Do not silently claim a player has joined before the connection
    succeeds.

## Discovery

Use UDP broadcast or another appropriate local discovery method after
verifying Android permissions and behavior on the target OS. Provide
manual IP entry as a fallback. Discovery should be limited to the local
network and should not require a cloud service.

## Network safety

-   Validate incoming messages.
-   Limit message sizes and rates.
-   Never trust client-submitted score totals.
-   Restrict host-only actions.
-   Handle malformed packets safely.
-   Do not expose a public internet server in the initial LAN-only
    release.

------------------------------------------------------------------------

# 11. Android 32-bit and 64-bit build requirements

## Required build variants

1.  ARMv7 32-bit APK: `armeabi-v7a`.
2.  ARM64 APK: `arm64-v8a`, if supported by the chosen Godot export
    templates/toolchain.
3.  Optional universal APK containing both ABIs if size and Android
    distribution requirements make it practical.

Do not assume one APK is automatically compatible with every Android
phone. Build and test each ABI variant.

## Export requirements

-   Use official Godot export templates matching the exact Godot editor
    version.
-   Configure Android SDK, build tools, and JDK versions recommended by
    that Godot version.
-   Set package name to a unique reverse-domain identifier chosen by the
    project owner.
-   Set app label, version, icon, orientation, and minimum Android API
    based on actual engine/plugin requirements.
-   Request only necessary permissions.
-   Camera permission is requested only for Camera Mode.
-   Do not request microphone, contacts, location, or storage access
    unless a documented feature genuinely requires it.
-   Sign release APK with a project-owned keystore. Never commit
    keystore passwords or private signing files to GitHub.
-   Keep debug and release export presets separate.

## ABI validation

Before declaring 32-bit support complete: - Inspect the generated APK's
native libraries/ABI. - Install the ARMv7 build on a real
ARMv7-compatible Android device. - Launch, play a complete solo match,
save progress, close, and relaunch. - Test camera permission flow if the
device has a camera. - Test LAN host and client on at least two physical
devices. - Record Android version, ABI, RAM, GPU, and test result.

------------------------------------------------------------------------

# 12. Low-end optimization plan

## Renderer and graphics

-   Start with Godot Compatibility renderer.
-   Prefer simple materials and unlit materials where suitable.
-   Avoid Vulkan-only features.
-   Avoid real-time global illumination.
-   Disable real-time shadows by default on Low.
-   Use low-poly meshes and simple collision shapes.
-   Use texture atlases where useful.
-   Compress textures and audio.
-   Limit transparency and overdraw.
-   Use object pooling for targets and effects.
-   Limit simultaneous active targets.

## Quality presets

  Setting                  Low    Medium                 High
  ----------------- ---------- --------- --------------------
  Target FPS                30        30          60 optional
  Shadows                  Off    Simple             Optional
  Particles           Very low       Low               Medium
  Render scale         60--70%       80%                 100%
  Texture quality          Low    Medium                 High
  Camera preview           Low    Medium     Higher if stable
  Effects              Minimal   Reduced   Full supported set

These are adjustable starting values, not guaranteed device
capabilities. Use device testing to select safe defaults.

## Runtime performance

-   Measure frame time, not just average FPS.
-   Avoid per-frame allocations.
-   Avoid unnecessary `_process()` work.
-   Use signals rather than repeated polling where possible.
-   Load scenes and assets asynchronously where appropriate.
-   Release camera resources when not in use.
-   Stop unused audio and animations.
-   Keep LAN updates compact.
-   Add a low-memory fallback.
-   Detect sustained frame drops and offer a lower preset; do not change
    settings repeatedly in a disruptive loop.

## Device test matrix

Test at minimum: - The user's Infinix Smart 9 HD. - One other low-end
Android device if available. - One mid-range Android device. - Android
emulator for basic UI and logic tests, but not as a replacement for
physical LAN/camera tests.

Record: - Android version. - CPU ABI. - RAM. - GPU and OpenGL ES
version. - FPS/frame-time. - Memory use. - Loading time. - Battery/heat
observations. - Crash logs.

------------------------------------------------------------------------

# 13. Settings screen

Include: - Graphics preset: Low / Medium / High. - FPS limit: 30 / 60 /
Auto, with unsupported choices disabled or explained. - Render scale. -
Camera Mode quality. - Camera Mode toggle/permission entry. - Touch
sensitivity. - Gyroscope toggle. - Gyroscope sensitivity. - Button
size. - HUD layout reset. - Master/music/SFX volume. - Vibration
toggle. - Language selection (English initially; Hindi can be added). -
Reset settings. - Privacy information. - Credits and asset licenses.

Save settings locally and apply them at the correct time. Validate
values when loading old or corrupted settings.

------------------------------------------------------------------------

# 14. Save data and local profile

Use Godot's `user://` storage path. Store: - Player name. - XP and
level. - Coins. - Unlocked cosmetics. - Selected loadout. - Settings. -
Best scores. - Mission progress. - Achievements.

Requirements: - Use versioned save data. - Handle missing/corrupt
files. - Keep a backup or safe default path where practical. - Do not
store camera frames. - Do not store passwords or sensitive personal
information. - Provide a reset profile option with confirmation.

------------------------------------------------------------------------

# 15. Suggested Godot project structure

``` text
LightTagLite/
├── project.godot
├── export_presets.cfg
├── README.md
├── PROJECT_STATUS.md
├── ASSET_LICENSES.md
├── scenes/
│   ├── boot/
│   │   └── boot.tscn
│   ├── menus/
│   │   ├── main_menu.tscn
│   │   ├── settings.tscn
│   │   ├── profile.tscn
│   │   ├── loadout.tscn
│   │   ├── gallery.tscn
│   │   ├── missions.tscn
│   │   └── rewards.tscn
│   ├── gameplay/
│   │   ├── solo_match.tscn
│   │   ├── practice_match.tscn
│   │   ├── classic_arena.tscn
│   │   ├── camera_mode.tscn
│   │   ├── target.tscn
│   │   └── training_drone.tscn
│   ├── multiplayer/
│   │   ├── lan_menu.tscn
│   │   ├── lan_lobby.tscn
│   │   └── multiplayer_match.tscn
│   └── ui/
│       ├── hud.tscn
│       ├── pause_menu.tscn
│       └── results.tscn
├── scripts/
│   ├── autoload/
│   │   ├── game_manager.gd
│   │   ├── scene_router.gd
│   │   ├── save_manager.gd
│   │   ├── audio_manager.gd
│   │   ├── settings_manager.gd
│   │   ├── profile_manager.gd
│   │   ├── performance_manager.gd
│   │   └── network_manager.gd
│   ├── gameplay/
│   │   ├── match_controller.gd
│   │   ├── player_controller.gd
│   │   ├── camera_controller.gd
│   │   ├── gyro_controller.gd
│   │   ├── target_manager.gd
│   │   ├── target.gd
│   │   ├── scoring_system.gd
│   │   └── mission_manager.gd
│   ├── multiplayer/
│   │   ├── lan_discovery.gd
│   │   ├── lan_lobby.gd
│   │   └── network_match.gd
│   └── ui/
│       ├── main_menu.gd
│       ├── hud.gd
│       └── settings_ui.gd
├── assets/
│   ├── models/
│   ├── materials/
│   ├── textures/
│   ├── animations/
│   ├── audio/
│   ├── fonts/
│   └── ui/
├── data/
│   ├── targets.json
│   ├── missions.json
│   ├── cosmetics.json
│   └── progression.json
└── tests/
    ├── save_data_test.gd
    ├── scoring_test.gd
    └── network_message_test.gd
```

The coding agent may adjust this structure if the final architecture is
cleaner, but it must preserve separation between UI, gameplay,
persistence, performance, and networking.

------------------------------------------------------------------------


# 16. Autoload / manager responsibilities

-   `GameManager`: current mode, match state, global game flow.
-   `SceneRouter`: safe scene transitions and loading.
-   `SaveManager`: versioned local save/load.
-   `AudioManager`: music and sound effect buses.
-   `SettingsManager`: settings validation and application.
-   `ProfileManager`: player profile and progression.
-   `PerformanceManager`: device capabilities and quality presets.
-   `NetworkManager`: host/client lifecycle and network state.

Avoid one giant script. Keep scripts focused, typed where practical, and
documented.

------------------------------------------------------------------------

# 17. Free tools and asset sources

Use these tools where appropriate: - Godot Engine:
https://godotengine.org/ - Godot documentation:
https://docs.godotengine.org/ - Blender: https://www.blender.org/ -
Kenney assets: https://kenney.nl/assets - Poly Haven:
https://polyhaven.com/ - Audacity: https://www.audacityteam.org/ - GIMP:
https://www.gimp.org/ - GitHub: https://github.com/ - Android Studio:
https://developer.android.com/studio

Before importing any asset: 1. Read its license. 2. Confirm
commercial/redistribution permissions for the intended release. 3.
Record creator, asset name, source, license, and modifications in
`ASSET_LICENSES.md`. 4. Do not use assets whose license is unclear. 5.
Prefer original simple assets made in Blender when a suitable licensed
asset is unavailable.

Do not depend on a random GitHub repository without reviewing its
maintenance status, license, Godot version, Android compatibility, and
security implications.

------------------------------------------------------------------------

# 18. Implementation phases

## Phase 1 --- Foundation

-   Create Godot project.
-   Configure Compatibility renderer.
-   Add project settings and Android landscape layout.
-   Create boot scene and scene router.
-   Add settings and local save managers.
-   Add basic original UI theme.
-   Verify editor run and Android debug export.

**Exit criteria:** App launches, navigates, saves settings, and exits
cleanly.

## Phase 2 --- Core solo gameplay

-   Create Classic 3D arena.
-   Implement touch look controls.
-   Implement reticle and target interaction.
-   Implement target spawning and pooling.
-   Implement score, timer, energy, and results.
-   Add practice tutorial.

**Exit criteria:** A complete solo round can be played, scored, saved,
and replayed.

## Phase 3 --- Camera Mode

-   Add camera permission flow.
-   Display camera preview.
-   Overlay screen-space targets and HUD.
-   Handle denial, unavailable camera, pause, and exit.
-   Ensure camera stops when mode ends.

**Exit criteria:** Camera Mode works on a compatible physical phone and
Classic Mode remains available if it fails.

## Phase 4 --- Content and progression

-   Add original robot/target designs.
-   Add animations and licensed/original sound.
-   Add gallery, loadout, missions, rewards, XP, and cosmetics.
-   Add profile and local leaderboard.

**Exit criteria:** All progression screens use real saved data and all
visible actions work.

## Phase 5 --- LAN multiplayer

-   Implement host/client connection.
-   Implement room lobby and ready state.
-   Implement local discovery.
-   Implement manual IP fallback.
-   Synchronize match state and score events.
-   Add disconnect handling and results.

**Exit criteria:** Two or more physical phones can complete a full match
over a hotspot with mobile data/internet disabled.

## Phase 6 --- Optimization and Android builds

-   Profile on target hardware.
-   Optimize models, textures, effects, and scripts.
-   Add quality presets and FPS limiter.
-   Export ARMv7 and ARM64 variants.
-   Test install, permissions, gameplay, save/load, and LAN.

**Exit criteria:** A tested ARMv7 build runs on the target
32-bit-compatible phone; all known limitations are documented.

## Phase 7 --- Release readiness

-   Fix crashes and high-priority bugs.
-   Verify licenses.
-   Add app icon, version, package identifier, and credits.
-   Create release build and signing instructions.
-   Produce final test report.

**Exit criteria:** Reproducible release APKs and complete source project
are delivered.

------------------------------------------------------------------------

# 19. Required testing checklist

## Navigation and UI

-   [ ] Every menu button works.
-   [ ] Android Back works correctly.
-   [ ] No duplicate scene transitions.
-   [ ] Small-screen layout is readable.
-   [ ] Pause/resume works.

## Gameplay

-   [ ] Solo match starts and ends.
-   [ ] Practice tutorial works.
-   [ ] Targets spawn and despawn correctly.
-   [ ] Score and accuracy are correct.
-   [ ] Energy/cooldown works.
-   [ ] Results are correct.
-   [ ] Replay works.

## Camera

-   [ ] Permission is requested only when needed.
-   [ ] Denied permission gives a usable fallback.
-   [ ] Missing camera gives a usable fallback.
-   [ ] Camera closes when leaving Camera Mode.
-   [ ] No camera frames are saved or uploaded.

## LAN

-   [ ] Host can create a room.
-   [ ] Client can discover or manually join.
-   [ ] Lobby player list updates.
-   [ ] Ready state works.
-   [ ] Host can start a match.
-   [ ] Match state synchronizes.
-   [ ] Scores are host-validated.
-   [ ] Client disconnect is handled.
-   [ ] Host disconnect is handled.
-   [ ] Match completes without internet.
-   [ ] Hotspot test passes on physical devices.

## Android

-   [ ] ARMv7 APK installs on compatible 32-bit Android.
-   [ ] ARM64 APK installs on compatible 64-bit Android.
-   [ ] App launches after force close/restart.
-   [ ] Save data persists.
-   [ ] Permissions are minimal and clear.
-   [ ] No critical crash on target device.
-   [ ] Performance and memory results are recorded.

------------------------------------------------------------------------

# 20. Definition of Done

The project is not complete until all of the following are true: 1. A
complete Godot source project is delivered. 2. The app runs as a native
Android APK. 3. ARMv7 build is tested on a compatible 32-bit Android
device. 4. ARM64 build is tested on a compatible 64-bit Android device,
if included. 5. Classic 3D mode works without camera permission. 6.
Camera Mode has a safe fallback. 7. Solo and Practice modes are playable
from start to finish. 8. Local profile and settings persist after
restart. 9. LAN multiplayer works between physical phones on the same
Wi-Fi/hotspot without internet. 10. Every visible button works. 11. No
placeholder screen is presented as a completed feature. 12. Asset
licenses and build instructions are documented. 13. Known bugs and
device limitations are listed in the final test report.

------------------------------------------------------------------------

# 21. Final instruction to the coding agent

Start by inspecting the installed Godot version, Android export
templates, SDK/JDK setup, and available project tools. Confirm that the
selected Godot version can export the required Android ABIs. Then create
the project and implement Phase 1.

Do not claim the game is finished until the Definition of Done checklist
has been tested. If work must be split across multiple sessions,
preserve the project files and update `PROJECT_STATUS.md` with: -
Current phase. - Completed features. - Files created/changed. - Tests
run and their results. - Known bugs. - Exact next steps.

Prioritize a small, stable, playable game over impressive but untested
features. Build the Classic 3D fallback and LAN foundation early. Add
Camera Mode as an optional layer, not as a dependency for the entire
game.
