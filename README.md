# Hermes Agent on Railway

Deploy [Nous Research's Hermes Agent](https://hermes-agent.nousresearch.com/docs/)
as a persistent gateway on Railway. Talk to it via Telegram (no public port
needed) or expose its OpenAI-compatible API server.

## What's here

| File | Purpose |
|------|---------|
| `Dockerfile` | Extends `nousresearch/hermes-agent`, keeps the s6 entrypoint, boots `gateway run`. |
| `railway.toml` | Tells Railway to build the Dockerfile and always-restart the service. |
| `.env.railway.example` | The env vars to paste into Railway → Variables. |

## Why it's set up this way

- **State lives in `/opt/data`** (config, memory, skills, keys) → it needs a
  **Railway volume mounted at `/opt/data`**, or it resets on every redeploy.
- **The `setup` wizard is interactive** and can't run on Railway → we configure
  everything **headlessly via env vars** instead.
- **Telegram uses long-polling** (outbound) → no inbound port or domain needed.
  The API server is optional and exposes the full toolset, so it's off by default.

## Deploy steps

### 1. Push this folder to GitHub
```bash
cd /Users/daniel/Code/hermes
git init && git add -A && git commit -m "Hermes on Railway"
gh repo create hermes-railway --private --source=. --push
```
(Or skip GitHub and use `railway up` from this folder with the Railway CLI.)

### 2. Create the Railway service
- railway.com → **New Project → Deploy from GitHub repo** → pick this repo.
  Railway auto-detects `railway.toml` and builds the `Dockerfile`.

### 3. Add a persistent volume  ← do not skip
- Service → **Variables/Settings → Volumes → New Volume**
- **Mount path:** `/opt/data`

### 4. Set environment variables
- Service → **Variables** → add the keys from `.env.railway.example`.
- Minimum to boot: an LLM provider key + `LLM_MODEL`, plus a `TELEGRAM_BOT_TOKEN`
  (get one from [@BotFather](https://t.me/BotFather)) and `TELEGRAM_ALLOWED_USERS`.

### 5. Deploy & use
- Trigger a deploy. Watch logs for the gateway coming up.
- Message your bot on Telegram. Done.

## Optional: expose the OpenAI-compatible API

Only if you want to call Hermes over HTTP (e.g. from Open WebUI / an OpenAI SDK):

1. In Variables, set:
   ```
   API_SERVER_ENABLED=true
   API_SERVER_HOST=0.0.0.0
   API_SERVER_PORT=8642
   API_SERVER_KEY=<openssl rand -hex 32>
   ```
2. Service → **Settings → Networking → Generate Domain**, set **target port = 8642**.
3. Call it:
   ```bash
   curl https://<your-app>.up.railway.app/v1/chat/completions \
     -H "Authorization: Bearer $API_SERVER_KEY" \
     -H "Content-Type: application/json" \
     -d '{"model":"hermes-agent","messages":[{"role":"user","content":"hi"}]}'
   ```
> ⚠️ The API server grants full agent access **including terminal commands**.
> `API_SERVER_KEY` is mandatory and keep `API_SERVER_CORS_ORIGINS` narrow.

## Notes & gotchas

- The official Compose file uses `network_mode: host` — that's for VPS hosts and
  is **not** used here; Railway routes by target port instead.
- Want to pre-seed non-secret settings (`config.yaml`, `SOUL.md`)? Run the wizard
  once locally (`docker run -it --rm -v ~/.hermes:/opt/data nousresearch/hermes-agent setup`),
  then copy the generated files into the Railway volume (via `railway run`/shell),
  or `COPY` them into `/opt/data` in the Dockerfile. Env vars still override.
- If the published image is unavailable, build locally from the cloned repo at
  `~/.hermes/hermes-agent` (`docker build -t hermes-agent .`) and change the
  Dockerfile's `FROM` to `hermes-agent`.
