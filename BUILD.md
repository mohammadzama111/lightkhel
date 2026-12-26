# Build and deploy

## Requirements
- Node.js 20+ and npm
- A phone or Chrome to test (Chrome DevTools device mode is enough for layout)

## Build
```bash
cd web
npm install
npm run build        # output goes to web/dist
```

The production build uses `base: '/lightkhel/'` because the site is served from a GitHub Pages project path. To build for a different path (or for local root serving):

```bash
VITE_BASE=/ npm run build
```

## Local preview of a production build
`vite preview` does not serve at `/lightkhel/`, so serve the built files from a folder with that name:

```bash
mkdir -p /tmp/serve/lightkhel && cp -r web/dist/* /tmp/serve/lightkhel/
cd /tmp/serve && python3 -m http.server 8088
# open http://127.0.0.1:8088/lightkhel/
```

## Deploy (GitHub Pages)
The repository root holds the built site (`index.html`, `assets/`, `models/`, `sounds/`, `icon.svg`, `manifest.webmanifest`) plus `.nojekyll`, so Pages can serve the root of `main` directly:

1. Push this repo to `mohammadzama111/lightkhel`.
2. Settings -> Pages -> Source: Deploy from a branch -> `main` / `(root)`.
3. Site: `https://mohammadzama111.github.io/lightkhel/`

`.nojekyll` must stay in the repo root, otherwise GitHub's Jekyll step drops folders that start with an underscore.

## Rebuilding the site files in the repo root
After `npm run build`, copy `web/dist/*` over the repo root files:

```bash
cp -r web/dist/* .
```

## Notes
- No environment variables and no API keys are needed for solo mode.
- The old `/api/*` and `/ws` proxy in `vite.config.ts` only matters for the retired Cloudflare Workers server; PeerJS multiplayer does not use it.
