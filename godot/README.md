# LightKhel - native Godot build

Native Android game (Godot 4.7.2, gl_compatibility, landscape). No WebView, no
ARCore: the AR mode uses the phone camera feed plus the gyroscope only.

## Run on a desktop
```
godot --path .                 # menu
godot --path . -- --arena      # jump straight into the arena
godot --path . -- --arena --selftest   # fires at the nearest drone, prints the result, quits
godot --path . -- --shot=/tmp/out.png  # saves a still and quits
```

## Build the APK
One file carrying both armeabi-v7a and arm64-v8a:
```
KS_PATH=/path/release.keystore KS_ALIAS=lightkhel KS_PASS=... dev/build_apk.sh
```
`export_presets.cfg` keeps the keystore fields blank on purpose; the script fills
them in at build time so no password is ever committed.

## Layout
- `scripts/main.gd` - menu (LIGHTKHEL mark, tabs, three mode cards)
- `scripts/arena.gd` - arena, first-person blaster, drone waves, HUD, audio
- `assets/models/blaster.glb`, `assets/models/drone.glb` - own models, built in Blender
- `assets/sfx/*.wav` - generated laser / empty / reload / hit sounds
- `data/game_spec.json` - weapon, slot and mode numbers

All art and audio here is original work made for this project.
