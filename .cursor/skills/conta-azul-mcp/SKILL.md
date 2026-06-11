---
name: conta-azul-mcp
description: Conta Azul GraphQL MCP server — OAuth connection workflows, cash flow reporting prompts, and local dev setup against conta-azul-service
---

# Conta Azul MCP Server

> **Related**: [Conta Azul Integration](../../api/.cursor/skills/conta-azul-integration/SKILL.md) | [Conta Azul API Reference](../../conta-azul-service/.cursor/skills/conta-azul-api-reference/SKILL.md) | [Conta Azul MCP Dev Deploy](../../conta-azul-mcp/.cursor/skills/deployment/conta-azul-mcp-dev-deploy/SKILL.md) | [Install MCP](../install-mcp/SKILL.md)

## Overview

The MCP server in this repo exposes the [conta-azul-service](../../conta-azul-service/) GraphQL API to AI clients via Apollo MCP Server introspection tools (`search`, `introspect`, `validate`, `execute`). Multi-step workflows are implemented as **prompts** in `prompts/`.

## Quick Start

```bash
# 1. Start Conta Azul Service
cd ../conta-azul-service && make dev

# 2. Start MCP server (JWT + schema refresh + Docker)
cd ../mcp && make dev
```

- MCP endpoint: `http://localhost:8001/mcp`
- GraphQL target: Conta Azul Service at `http://localhost:8000/graphql`

## MCP Prompts

| Prompt | Actions | Purpose |
|--------|---------|---------|
| `conta_azul_auth` | `get_authorization_url`, `setup_connection`, `validate`, `refresh`, `disconnect` | OAuth token lifecycle |
| `conta_azul_cashflow` | `daily_report`, `multi_store_report`, `validate_then_report` | Daily cash flow reports |
| `conta_azul_onboarding` | `onboard_store` | End-to-end store connection |

### Example client requests

- *"Use conta_azul_auth with action validate and store_id store-1"*
- *"Use conta_azul_cashflow with action multi_store_report, store_ids store-1,store-2, start_date 2026-06-01, end_date 2026-06-30"*
- *"Use conta_azul_onboarding with action onboard_store and store_id new-store"*

## GraphQL Operations

| Type | Operation | Notes |
|------|-----------|-------|
| Query | `authorizationUrl(storeId)` | Returns OAuth URL + state |
| Query | `validateConnection(storeId)` | Auto-refreshes near expiry |
| Query | `dailyCashFlow(storeIds, startDate, endDate, ...)` | Multi-store aggregation |
| Query | `contaAzulCostCenters(storeId, ...)` | Paginated cost centers |
| Query | `contaAzulCategories(storeId, ...)` | Chart-of-accounts categories |
| Query | `contaAzulFinancialAccounts(storeId, ...)` | Bank/cash accounts |
| Query | `contaAzulReceivables` / `contaAzulPayables` | Financial events by date range |
| Query | `contaAzulInstallments(storeId, eventId)` | Installments for an event |
| Query | `contaAzulTransfers` / `contaAzulFinancialChanges` / `contaAzulOpeningBalances` | Period-scoped reference data |
| Mutation | `setupConnection(storeId, code, state)` | Complete OAuth |
| Mutation | `refreshConnection(storeId)` | Manual token refresh |
| Mutation | `disconnectStore(storeId)` | Remove tokens |

All finance queries use Relay-style `first`/`after` pagination and require a connected `storeId`.

## Auth

MCP forwards a bearer token to Conta Azul Service (`Authorization` header in [config/mcp.yaml](../config/mcp.yaml)).

```bash
make sync-auth
```

`sync-auth` calls [scripts/sync-conta-azul-auth.sh](../scripts/sync-conta-azul-auth.sh):

| When | Behavior |
|------|----------|
| `KEYCLOAK_URL` set in `mcp/.env` | `client_credentials` against realm `avcd` client `avcd-conta-azul-api` → writes `MCP_AUTH_BEARER` |
| Otherwise | HS256 JWT via `conta-azul-service/scripts/generate_jwt.py` (local legacy) |

**Production / dev deploy:** Keycloak M2M only — Infisical `avcd-conta-azul-mcp` stores `KEYCLOAK_CLIENT_SECRET`; service validates RS256 with audience `https://dev.avocado.tech/conta-azul-service`. Deployed MCP endpoint: `https://dev.avocado.tech/mcp` (see [conta-azul-mcp-dev-deploy](../../conta-azul-mcp/.cursor/skills/deployment/conta-azul-mcp-dev-deploy/SKILL.md)).

**Local Keycloak:** realm import includes `avcd-conta-azul-api` (secret `local-conta-azul-api-client-secret`) and scope `avcd-conta-azul-audience` → `http://localhost:8000`. Set matching vars in `mcp/.env` and `conta-azul-service/.env` (`KEYCLOAK_ENABLED=true`, `JWT_REQUIRED=true`).

## Configuration

| File | Purpose |
|------|---------|
| [config/mcp.yaml](../config/mcp.yaml) | Endpoint, auth header, introspection tools |
| [schema.graphql](../schema.graphql) | Cached schema (`make introspect`) |
| [docker-compose.yml](../docker-compose.yml) | Apollo MCP Server on port 8001 |

Docker uses `http://host.docker.internal:8000/graphql` to reach the service on the host.

## After schema changes

```bash
make introspect
make dev-down && make dev
make test
```

## Cash flow notes

- **receipts** / **payments** — settled receivables and payables
- **useSettlementDate: true** — matches Conta Azul web Fluxo de caixa (slower, fetches installment details)
- **useSettlementDate: false** — uses competence date (faster, approximate)

## Common Issues

| Issue | Solution |
|-------|----------|
| `CONTA_AZUL_ENABLED=false` | Set `CONTA_AZUL_ENABLED=true` and OAuth credentials in conta-azul-service `.env` |
| MCP cannot reach API | Ensure conta-azul-service is on host port 8000; Docker uses `host.docker.internal` |
| OAuth state mismatch | Restart onboarding; never reuse stale `state` values |
| Empty cash flow | Confirm store is connected via `validate`; check date range |
| JWT 401 | Run `make sync-auth`; Keycloak: check `KEYCLOAK_CLIENT_SECRET` and audience match; HS256 fallback: align `JWT_SECRET` |

## Testing

```bash
make dev
make test          # unit + e2e (requires MCP running)
make inspector     # MCP Inspector UI
```

Conta Azul-specific e2e tests: [tests/e2e/conta-azul-mcp.e2e-spec.ts](../tests/e2e/conta-azul-mcp.e2e-spec.ts)

## References

- [Apollo MCP Server](https://github.com/apollographql/apollo-mcp-server)
- [conta-azul-service README](../../conta-azul-service/README.md)
- [MCP Prompts doc](../docs/PROMPTS.md)
