# ASSET_LICENSES

Every asset in this project is either made for this project or carries a licence that allows
commercial use and redistribution. No asset from another game has been copied or extracted.

| Asset | Path | Source | Creator | Licence | Modifications |
| --- | --- | --- | --- | --- | --- |
| Tag device model (v1) | `assets/models/blaster.glb` | Built for this project | Project | Original work | To be rebuilt as an energy emitter per spec |
| Training drone model | `assets/models/drone.glb` | Built for this project | Project | Original work | none |
| Tag / hit / empty / reload / click sounds | `assets/sfx/{laser,hit,empty,reload,click}.wav` | Synthesised for this project | Project | Original work | none |
| Ambient loop, wave cue, UI toggle, tag confirm | `assets/sfx/{ambient_loop,wave_start,ui_toggle,tag_ok}.wav` | Synthesised for this project with a Python generator (sine layers, envelopes, 22.05 kHz mono) | Project | Original work | none |
| Launcher icon (adaptive foreground/background + legacy) | `assets/icon/icon*.png` | Rendered from `assets/models/emitter.glb` in Blender for this project | Project | Original work | Cropped, centred, composited onto a generated background |
| UI theme, shaders, card art | `assets/theme/`, `assets/shaders/`, `scenes/` | Written for this project | Project | Original work | none |
| Barlow (Regular) | `assets/fonts/Barlow-Regular.ttf` | Google Fonts / github.com/jpt/barlow | Copyright 2017 The Barlow Project Authors | SIL Open Font License 1.1 (`assets/fonts/OFL.txt`) | none |
| Barlow Condensed (Medium, SemiBold Italic, Bold Italic) | `assets/fonts/BarlowCondensed-*.ttf` | Google Fonts / github.com/jpt/barlow | Copyright 2017 The Barlow Project Authors | SIL Open Font License 1.1 (`assets/fonts/OFL.txt`) | none |
| Godot Engine | engine | godotengine.org | Godot contributors | MIT | none |

## Rules applied

- Nothing is extracted from an installed APK, and no other game's art, logo, title, sound or
  animation is used.
- Layout conventions (a menu with tabs, cards, a build screen) are not assets; every pixel,
  mesh, shader and sound here was produced for this project.
- New assets must be added to this table before they ship.
- No third-party audio samples or music are used. Every sound in `assets/sfx/` was generated
  inside this repository, so no attribution or share-alike obligation applies to them.
- The only third-party files are the Barlow fonts (SIL OFL 1.1, licence text shipped at
  `assets/fonts/OFL.txt`) and the Godot engine itself (MIT).
