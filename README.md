# Jade Caravan

An original Silk Road-style 3D MMORPG prototype: start in the trade town of Lanmen, fight mobs on the Reedwind Plain, level classes and skills, manage your inventory and use the built-in auto-hunt autopilot.

**Live:** https://jade-caravan.coolsolutions.ch · Part of the AI projects on [CoolSolutions.ch](https://coolsolutions.ch) · This repository is the source of truth.

## Setup & Secrets

No secrets, environment variables or databases are needed. The only Worker binding is `ASSETS` (Static Assets). Deploying needs a Cloudflare account (`npx wrangler login`).

## Build & deploy

Needs Godot 4.7.2 with web export templates (on PATH as `godot`) and [uv](https://docs.astral.sh/uv/).

```bash
./export-web.sh                 # Godot web export
bash deploy/prepare.sh          # deploy/public + precompressed wasm
cd deploy && npx wrangler deploy
```
