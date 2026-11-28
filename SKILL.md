---
name: zcode-credit
description: Use the ZCode desktop app's Z.ai coding-plan credit outside the app — mint a project access token, run the zcredit gateway for opencode or other Anthropic/OpenAI clients, capture the login token, or fix the "Select a model" / dead-credential state after the ZCode desktop app clobbers the shared login.
---

# zcredit — ZCode's Z.ai credit for any CLI

`zcredit` (this folder, executable; also `~/.local/bin/zcredit`) turns the ZCode
desktop app's claimed Z.ai credit into something any HTTP client can use. It
keeps its own Keychain copy of the login token so the desktop app cannot break
it, and mints short-lived project access tokens (PATs) on demand.

## When you land here

| Symptom | Meaning | Action |
|---|---|---|
| `zcode --prompt` says `Select a model before sending a message` | shared credential store has no OAuth token — desktop app clobbered it | `zcredit login --quit-app`, then retry |
| `project_token_login_failed` | stored OAuth token server-side invalidated (a newer login elsewhere) | same: re-login + recapture |
| `zcredit status` says capture FAILED | captured token also invalidated | same |
| gateway 401s once then works | PAT expired mid-use | automatic; only fix if repeated |

## Steps

1. `zcredit status` — shows shared-store state and whether zcredit's own
   captured token still passes business login. Done when it prints
   `token validity: OK`.
2. If not OK: `zcredit login --quit-app` — quits ZCode, runs `zcode login zai`
   (user clicks authorize in the browser), captures the OAuth token into the
   Keychain item `zcredit`/`zai`, mints once to cache org/project/key ids,
   relaunches the desktop app. Done when it prints `captured token + minted PAT`.
3. `zcredit mint` — prints a fresh PAT (stdout) with expiry (stderr). This is
   the "extracted token": it works as `Authorization: Bearer` against
   `https://api.z.ai/api/anthropic/v1/messages` (Anthropic wire format) and
   `https://api.z.ai/api/paas/v4/chat/completions` (OpenAI wire format).
   Completion: a curl to either endpoint returns 200 with model output.
4. `zcredit serve` — local gateway `http://127.0.0.1:8231` forwarding both wire
   formats with auto-refreshed PATs. It prints a ready-made opencode provider
   block (`baseURL http://127.0.0.1:8231/api/anthropic`, dummy apiKey).
   Completion: `curl http://127.0.0.1:8231/__zcredit/health` returns ok, and a
   one-shot chat through the gateway answers.
5. `zcredit tui` — curses TUI: live quota panel (start-plan buckets from
   `zcode.z.ai/api/v1/zcode-plan/billing/balance` via the zcode JWT +
   `X-Device-Mid` from `~/.zcode/v2/telemetry-state.json`; Coding Max windows
   from `api.z.ai/api/monitor/usage/quota/limit` via the raw PAT), Tab model
   picker, ^R refresh, chat with per-turn usage. Server burns renewable daily
   buckets first; the weekend pack is overflow. Completion: panel shows live
   numbers and a chat turn round-trips.
6. `zcredit chat` — minimal REPL directly against the API (no gateway needed).

## Wired clients

- **omp / pi (oh-my-pi)**: `~/.omp/agent/models.yml` — provider `zcredit` with
  `baseUrl: http://127.0.0.1:8231/api/anthropic`, `apiKey: zcredit`,
  `api: anthropic-messages`, models GLM-5.3-Flash / GLM-5.4 / GLM-5.3
  (`reasoning: true`). Verified: `omp --model zcredit/GLM-5.3-Flash "…"`.
  omp's own `zai` provider key stays untouched — `zcredit/*` runs on the
  coding-plan credit instead of the standard API key.
- **opencode**: provider entry in `~/.config/opencode/opencode.json` (options
  baseURL/apiKey nesting; the serve command prints it copy-ready).
- **9router** (decolua/9router, OpenAI-compatible router): Dashboard →
  Providers → custom endpoint with
  `baseUrl http://127.0.0.1:8231/api/paas/v4`, apiKey `zcredit`, models
  GLM-5.3-Flash/GLM-5.4. 9router in Docker cannot reach a loopback-bound
  gateway — start `zcredit serve --host 0.0.0.0` and point it at
  `http://host.docker.internal:8231/api/paas/v4`.

## Reference — how the pieces fit

- **Shared store**: `~/.zcode/v2/credentials.json`, values
  `enc:v2:os:<24-hex key fingerprint>:<iv>.<tag>.<ciphertext>` (base64url,
  AES-256-GCM). Key: Keychain service `ZCode Credential Encryption`, account =
  sha256(absolute credentials path); read with
  `security find-generic-password -s … -a <sha256> -w` (the password is itself
  the base64url 32-byte key). AES-GCM runs in an embedded node helper —
  `@napi-rs/keyring` returns undefined under mise node 24, so the `security`
  CLI is the reliable read path. The CLI (`zcode`) and desktop app share the store.
- **Token chain**: OAuth token → `POST /api/auth/z/login` (business JWT) →
  `GET /api/biz/customer/getCustomerInfo` (raw JWT, no Bearer) → org
  `默认机构` / project `默认项目` →
  `/api/biz/v1/organization/{org}/projects/{proj}/api_keys` (reuse or create
  `zcode-api-key`, usageScene 1) → `POST .../api_keys/{id}/access_tokens`
  `{clientType:"zcode", clientVersion:"4.0.0"}` → PAT in `data.accessToken`
  with `data.expiresAt` epoch (TTL ≈ 4 h). All against `https://api.z.ai`.
  GLM models emit a `thinking` block before text — give `max_tokens` headroom
  or replies come back empty.
- **Desktop clobber**: launching/refreshing the ZCode desktop app rewrites the
  shared store and drops `oauth:zai:access_token`. zcredit's own Keychain item
  (`zcredit`/`zai`) is immune; only a *newer login elsewhere* invalidates it
  server-side.
- **CLI builds**: `~/.local/bin/zcode` wraps the source build at
  `~/zcode-build` (zai-org/ZCode, node 24.14 via mise) with
  `ZCODE_BUILTIN_PROVIDER_CONFIG_FILE` pointing at the app's
  `config/provider/zcode-builtin.json`. The app-bundled
  `Resources/glm/zcode.cjs` also works standalone for `--prompt` once
  `Resources/glm/node_modules/@napi-rs/keyring` exists (shim: package.json +
  index.js re-exporting the `.node` from `app.asar.unpacked`); app updates wipe
  the shim.
- **Plans**: `account:zai-start-plan` (claimed WEEKEND BUILD / daily start
  credit, GLM-5.3-Flash) and `account:zai-individual-coding-plan` (Coding Max,
  GLM-5.4) — default model selection lives in
  `~/.zcode/v2/provider_config.json` `config.defaultModelSelection`; the
  gateway is plan-agnostic (server-side routing).
- **opencode**: the provider entry nests `baseURL`/`apiKey` under `options`
  (the JSON `zcredit serve` prints is copy-ready). opencode's global config
  fails to load if any provider references a missing `{file:…}` key — create a
  placeholder `~/.config/opencode/meta-api-key` if it is absent.
