#!/usr/bin/env bash
# Fetch MCP_AUTH_BEARER for Conta Azul Service: Keycloak client_credentials or HS256 fallback.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENV_FILE="${ROOT}/.env"

# Load .env without overriding existing shell exports
if [[ -f "$ENV_FILE" ]]; then
  set -a
  # shellcheck disable=SC1090
  source "$ENV_FILE"
  set +a
fi

write_bearer() {
  local token="$1"
  if [[ -z "$token" ]]; then
    echo "Error: empty token" >&2
    exit 1
  fi
  if [[ -f "$ENV_FILE" ]] && grep -q '^MCP_AUTH_BEARER=' "$ENV_FILE"; then
    if [[ "$(uname)" == "Darwin" ]]; then
      sed -i '' "s|^MCP_AUTH_BEARER=.*|MCP_AUTH_BEARER=${token}|" "$ENV_FILE"
    else
      sed -i "s|^MCP_AUTH_BEARER=.*|MCP_AUTH_BEARER=${token}|" "$ENV_FILE"
    fi
  else
    echo "MCP_AUTH_BEARER=${token}" >> "$ENV_FILE"
  fi
  echo "Updated .env with MCP_AUTH_BEARER"
}

if [[ -n "${KEYCLOAK_URL:-}" ]]; then
  : "${KEYCLOAK_REALM:=avcd}"
  : "${KEYCLOAK_CLIENT_ID:=avcd-conta-azul-api}"
  if [[ -z "${KEYCLOAK_CLIENT_SECRET:-}" ]]; then
    echo "Error: KEYCLOAK_URL is set but KEYCLOAK_CLIENT_SECRET is missing" >&2
    exit 1
  fi
  TOKEN_URL="${KEYCLOAK_URL%/}/realms/${KEYCLOAK_REALM}/protocol/openid-connect/token"
  echo "Fetching Keycloak access token from ${TOKEN_URL} ..."
  RESPONSE="$(curl -sf -X POST "$TOKEN_URL" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "grant_type=client_credentials" \
    -d "client_id=${KEYCLOAK_CLIENT_ID}" \
    -d "client_secret=${KEYCLOAK_CLIENT_SECRET}")"
  TOKEN="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["access_token"])' <<<"$RESPONSE")"
  write_bearer "$TOKEN"
  exit 0
fi

echo "KEYCLOAK_URL not set — generating HS256 JWT via conta-azul-yoga-subgraph ..."
JWT_SECRET="${JWT_SECRET:-test-secret-change-in-production}"
TOKEN="$(cd "${ROOT}/../conta-azul-yoga-subgraph" && JWT_SECRET="$JWT_SECRET" node scripts/generate-worker-jwt.mjs 2>/dev/null)"
if [[ -z "$TOKEN" ]]; then
  echo "Error: Could not generate JWT. Is conta-azul-yoga-subgraph set up (npm install)?" >&2
  exit 1
fi
write_bearer "$TOKEN"
