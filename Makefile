.DEFAULT_GOAL := help

COMPOSE ?= docker compose
COMPOSE_FILES ?= -f docker-compose.yml

INFISICAL_API_URL ?= https://secrets.avcd.ai/api
INFISICAL_PROJECT_ID ?=
INFISICAL_SECRET_PATH ?= /
INFISICAL_ENV ?= dev
INFISICAL_PUSH_FILE ?= .env.infisical
INFISICAL_PULL_FILE ?= .env.infisical.pull
INFISICAL_CREDENTIALS_FILE ?= ../infisical/.env
INFISICAL_SECRET_KEYS_FILE ?= config/infisical-secret-keys.list

.PHONY: help dev dev-build dev-down dev-logs dev-clean inspector introspect sync-auth health check-deps test \
	infisical-check pull-secrets upload-secrets validate-secrets bootstrap-deploy-secrets set-github-env

API_URL ?= http://localhost:8000
CONTA_AZUL_GRAPHQL_URL ?= http://localhost:8000/graphql
LOCALAUTH0_URL ?= http://127.0.0.1:3010
DEV_API_KEY ?= dev-api-key-for-testing-12345
JWT_SECRET ?= test-secret-change-in-production

help:
	@echo "Conta Azul GraphQL MCP Server"
	@echo ""
	@echo "Prerequisites: Conta Azul Yoga subgraph on port 4000 (cd ../conta-azul-yoga-subgraph && make dev)"
	@echo ""
	@echo "  make sync-auth     Generate JWT for Conta Azul Service into .env"
	@echo "  make dev           Sync auth, introspect, and start MCP server"
	@echo "  make dev-build     Pull fresh image and start"
	@echo "  make dev-down      Stop MCP server"
	@echo "  make dev-logs      Follow MCP logs"
	@echo "  make dev-clean     Stop and remove containers"
	@echo "  make introspect    Refresh schema.graphql from live API (Rover)"
	@echo "  make health        Check MCP + API health"
	@echo "  make test          Run MCP e2e tests (requires make dev)"
	@echo "  make inspector     Launch MCP Inspector UI"
	@echo ""
	@echo "Infisical (avcd-mcp):"
	@echo "  make bootstrap-deploy-secrets  Build .env.infisical from .env"
	@echo "  make upload-secrets            Upload secrets to Infisical"
	@echo "  make validate-secrets          Verify required secrets exist"
	@echo "  make set-github-env            Push .env.github vars to GitHub development"
	@echo ""
	@echo "MCP endpoint: http://localhost:8001/mcp"

check-deps:
	@echo "Checking dependencies..."
	@docker --version > /dev/null 2>&1 || (echo "Error: Docker not found." && exit 1)
	@docker compose version > /dev/null 2>&1 || docker-compose --version > /dev/null 2>&1 || (echo "Error: Docker Compose not found." && exit 1)
	@docker network inspect avcd-local > /dev/null 2>&1 || (echo "Error: avcd-local network missing. Run: cd ../api && make db" && exit 1)
	@echo "All dependencies satisfied."

sync-auth:
	@chmod +x scripts/sync-conta-azul-auth.sh
	@JWT_SECRET="$(JWT_SECRET)" ./scripts/sync-conta-azul-auth.sh

dev: check-deps sync-auth introspect
	@echo "Starting Conta Azul MCP Server (introspection tools: execute, search, validate, introspect)..."
	@echo "Endpoint: http://localhost:8001/mcp"
	$(COMPOSE) $(COMPOSE_FILES) up -d --build
	@sleep 3
	@$(COMPOSE) $(COMPOSE_FILES) ps
	@echo "Ready. Schema-driven tools only — update API then make dev to refresh."

dev-build:
	@echo "Pulling fresh Apollo MCP Server image..."
	$(COMPOSE) $(COMPOSE_FILES) down 2>/dev/null || true
	$(COMPOSE) $(COMPOSE_FILES) pull
	$(MAKE) sync-auth
	$(COMPOSE) $(COMPOSE_FILES) up -d --build
	@echo "Build complete."

dev-down:
	$(COMPOSE) $(COMPOSE_FILES) down
	@echo "MCP server stopped."

dev-logs:
	$(COMPOSE) $(COMPOSE_FILES) logs -f

dev-clean:
	$(COMPOSE) $(COMPOSE_FILES) down -v --remove-orphans
	@echo "Cleanup complete."

introspect:
	@command -v rover > /dev/null 2>&1 || (echo "Error: Rover CLI not found." && exit 1)
	@echo "Introspecting $(CONTA_AZUL_GRAPHQL_URL) ..."
	@if [ -f .env ] && grep -q '^MCP_AUTH_BEARER=' .env; then \
	  TOKEN=$$(grep '^MCP_AUTH_BEARER=' .env | cut -d= -f2-); \
	  rover graph introspect "$(CONTA_AZUL_GRAPHQL_URL)" --header "Authorization: Bearer $$TOKEN" > schema.graphql; \
	else \
	  rover graph introspect "$(CONTA_AZUL_GRAPHQL_URL)" > schema.graphql; \
	fi
	@echo "Schema saved to schema.graphql ($$(wc -l < schema.graphql | tr -d ' ') lines)"

inspector:
	@command -v npx > /dev/null 2>&1 || (echo "Error: npx not found." && exit 1)
	npx @modelcontextprotocol/inspector http://127.0.0.1:8001/mcp --transport http

health:
	@echo "MCP Server (port 8001):"
	@curl -sf -X POST http://localhost:8001/mcp \
	  -H "Content-Type: application/json" \
	  -H "Accept: application/json, text/event-stream" \
	  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"health","version":"1.0"}}}' \
	  > /dev/null 2>&1 && echo "  OK" || echo "  Not responding"
	@echo "AVCD API (port 8000):"
	@curl -sf $(CONTA_AZUL_GRAPHQL_URL) -X POST -H "Content-Type: application/json" -d '{"query":"{ __typename }"}' > /dev/null 2>&1 && echo "  OK" || echo "  Not responding"

test:
	@test -d node_modules || npm install
	npm test

infisical-check:
	@command -v infisical >/dev/null 2>&1 || (echo "❌ Infisical CLI not installed" && exit 1)
	@test -f "$(INFISICAL_CREDENTIALS_FILE)" || test -n "$$INFISICAL_CLIENT_ID" || (echo "❌ Missing Infisical credentials" && exit 1)
	@echo "✓ Infisical CLI ready"

bootstrap-deploy-secrets:
	@chmod +x scripts/bootstrap-deploy-secrets.sh
	@./scripts/bootstrap-deploy-secrets.sh

upload-secrets: infisical-check
	@chmod +x scripts/infisical-upload-env.sh
	@INFISICAL_PROJECT_ID="$(INFISICAL_PROJECT_ID)" ./scripts/infisical-upload-env.sh

pull-secrets: infisical-check
	@set -a; [ -f "$(INFISICAL_CREDENTIALS_FILE)" ] && . "$(INFISICAL_CREDENTIALS_FILE)"; set +a; \
	INFISICAL_TOKEN=$$(infisical login --method=universal-auth \
	  --client-id="$$INFISICAL_CLIENT_ID" --client-secret="$$INFISICAL_CLIENT_SECRET" \
	  --domain="$${INFISICAL_API_URL%/api}" --silent --plain); \
	infisical export --env="$(INFISICAL_ENV)" --path="$(INFISICAL_SECRET_PATH)" \
	  --projectId="$(INFISICAL_PROJECT_ID)" --token="$$INFISICAL_TOKEN" \
	  --format=dotenv --domain="$${INFISICAL_API_URL%/api}" --silent > "$(INFISICAL_PULL_FILE)"; \
	echo "✓ Exported → $(INFISICAL_PULL_FILE)"

validate-secrets: infisical-check
	@chmod +x scripts/validate-infisical-deploy.sh
	@INFISICAL_PROJECT_ID="$(INFISICAL_PROJECT_ID)" ./scripts/validate-infisical-deploy.sh

set-github-env:
	@chmod +x scripts/set-github-env.sh
	@set -a; [ -f .env.github ] && . ./.env.github; set +a; ./scripts/set-github-env.sh development
