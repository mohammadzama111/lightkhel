# LightKhel

AR laser tag for phones. Aapka kamra, aapka arena.

Your phone is the blaster. Point it, the gyro aims, drones and friends show up in the camera view. No ARCore, no headset, no account, no paid key.

**Play:** https://mohammadzama111.github.io/lightkhel/

## What works today
- **Solo AR**: 5 drone archetypes, boss waves, radar compass, health/ammo HUD, wave and score tracking
- **Gyro aiming** with drag-to-aim fallback (works on phones without motion sensors)
- **3D gunsmith**: 23 weapons, 21 compressed PBR models, per-weapon fire modes, skins, attachments
- **Supply drops** and armory
- **Graphics auto mode**: detects RAM, cores and GPU and picks Light / Medium / High. Manual override in Settings. Light targets 2-3 GB RAM phones (85% render scale, no antialias, max 4 drones)
- **Offline first**: solo mode needs no server at all

## In progress
- PeerJS LAN multiplayer (4-letter room code, host-authoritative, no accounts)
- Loadout screen, pause menu, match result, rank and daily reward, tutorial
- Universal APK (armv7 + arm64 in one file) for phones without ARCore

## Controls
- **Aim**: turn the phone (gyro) or drag on screen
- **Fire**: HOLD button (bottom right)
- **Reload / Aim / Tech**: bottom bar
- **HUD**: reposition every control, drag to taste
- **Recenter**: bring drones back in front of you

## Build
See [BUILD.md](./BUILD.md). Short version:
```bash
cd web && npm install && npm run build
```
The site is built for the GitHub Pages project path `/lightkhel/`.

## Credit and licence
LightKhel is built on **[OpenLightWars AR](https://github.com/HrshD1eux/open-light-wars-ar)** by HrshD1eux, MIT licensed. The MIT licence text is kept unchanged in [LICENSE](./LICENSE). 3D weapon and drone models come from that project; see [ASSETS_ATTRIBUTION.md](./ASSETS_ATTRIBUTION.md).

Changes from the base: rebrand (name, logo, dark theme, palette), device-aware graphics tiers with manual override, mobile HUD layout fixes, and an in-progress PeerJS multiplayer path replacing the Cloudflare Workers server.

Licence: MIT. Keep the copyright notice if you fork.
