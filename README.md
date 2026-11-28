# zcode-credit

Use the [ZCode](https://github.com/zai-org/ZCode) desktop app's Z.ai coding-plan
credit from any CLI — no API key, no per-token billing. The claimed plans
(WEEKEND BUILD / Start Plan / GLM Coding Max) power opencode, omp, 9router, or
plain curl through a local gateway.

```
ZCode.app login ──► ~/.zcode/v2/credentials.json (Keychain AES-256-GCM)
                            │  zcredit captures its own copy
                            ▼
        OAuth token ──► business JWT ──► project api-key ──► PAT (≈4 h)
                            │
                            ▼
        zcredit serve ── 127.0.0.1:8231 ──► api.z.ai (anthropic + openai wire)
```

## Install

```bash
git clone https://github.com/laris-co/zcode-credit.git ~/.agents/skills/zcode-credit
ln -sf ~/.agents/skills/zcode-credit/zcredit ~/.local/bin/zcredit
```

Requires: macOS Keychain, `node` (AES-GCM helper), the `zcode` CLI on PATH
(built from zai-org/ZCode) for the one-time `zcredit login`.

## Use

```bash
zcredit status          # shared store + captured-token health
zcredit login --quit-app  # browser OAuth → capture (desktop app quit during)
zcredit mint            # print a short-lived project access token
zcredit serve           # gateway: /api/anthropic + /api/paas/v4 on :8231
zcredit tui             # curses TUI: quota panel, model picker, chat
zcredit chat            # plain REPL
```

Client wiring snippets (opencode, omp models.yml, 9router) live in
[SKILL.md](SKILL.md).

## Facts worth knowing

- The ZCode desktop app clobbers the shared credential store on relaunch;
  zcredit's own Keychain item is immune. Only a newer login elsewhere
  invalidates it.
- Server burn order (observed): renewable daily buckets first, the weekend
  one-time pack is overflow, Coding Max barely touched via this path.
- GLM models emit a `thinking` block before text — give `max_tokens` headroom.
