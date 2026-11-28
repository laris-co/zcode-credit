# 9router wiring (decolua/9router — OpenAI-compatible router)

Dashboard (http://localhost:20128) → Providers → custom OpenAI-compatible
endpoint:

- Base URL: `http://127.0.0.1:8231/api/paas/v4`
- API key: `zcredit`
- Models: `GLM-5.3-Flash`, `GLM-5.4`, `GLM-5.3`

Docker-hosted 9router cannot reach a loopback-bound gateway. Start the gateway
wide and use the Docker host alias instead:

```bash
zcredit serve --host 0.0.0.0
# 9router baseUrl: http://host.docker.internal:8231/api/paas/v4
```

Verify from the 9router host:

```bash
curl http://127.0.0.1:8231/api/paas/v4/chat/completions \
  -H "Authorization: Bearer zcredit" -H "Content-Type: application/json" \
  -d '{"model":"GLM-5.3-Flash","max_tokens":1024,"messages":[{"role":"user","content":"Reply: ROUTER-OK"}]}'
```
