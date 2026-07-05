.DEFAULT_GOAL := help

COMPOSE ?= docker compose
COMPOSE_FILES ?= -f docker-compose.yml
ENV_FILE ?= .env
METAMCP_PORT ?= 12008
MCP_ENDPOINT_NAME ?= avcd
MCP_GATEWAY_URL ?= http://localhost:$(METAMCP_PORT)/metamcp/$(MCP_ENDPOINT_NAME)/mcp

ifneq (,$(wildcard $(ENV_FILE)))
include $(ENV_FILE)
export
endif

INFISICAL_API_URL ?= https://secrets.avcd.ai/api
INFISICAL_PROJECT_ID ?=
INFISICAL_SECRET_PATH ?= /mcp
INFISICAL_ENV ?= dev
INFISICAL_PUSH_FILE ?= .env.infisical
INFISICAL_PULL_FILE ?= .env.infisical.pull
INFISICAL_CREDENTIALS_FILE ?= ../infisical/.env
INFISICAL_SECRET_KEYS_FILE ?= config/infisical-secret-keys.list

.PHONY: help dev dev-down dev-logs bootstrap health inspector test test-unit test-e2e check-deps infisical-check upload-secrets upload-secrets-dev bootstrap-deploy-secrets validate-secrets set-github-env

help:
	@echo "AVCD MCP Gateway — MetaMCP aggregates conta-azul-mcp with JWT forward_headers"
	@echo ""
	@echo "Prerequisites:"
	@echo "  - conta-azul-mcp on port 8002 (cd ../conta-azul-mcp && make dev)"
	@echo "  - avcd-local Docker network (created by conta-azul-mcp make dev)"
	@echo ""
	@echo "  make dev           Start MetaMCP + Postgres + bootstrap"
	@echo "  make dev-down      Stop gateway stack"
	@echo "  make dev-logs      Follow MetaMCP logs"
	@echo "  make bootstrap     Re-run upstream registration (idempotent)"
	@echo "  make health        MCP initialize against gateway endpoint"
	@echo "  make inspector     Launch MCP Inspector UI"
	@echo "  make test          Run all tests"
	@echo "  make test-unit     Run unit tests (bootstrap + deploy contract)"
	@echo "  make test-e2e      Run E2E tests (requires running stack)"
	@echo ""
	@echo "Deployment (CI/CD only — do not deploy locally):"
	@echo "  gh workflow run deploy-digitalocean-dev.yml -R Avocado-Technology/mcp"
	@echo "  make upload-secrets      Upload .env.infisical → Infisical (dev)"
	@echo "  make bootstrap-deploy-secrets  Create empty .env.infisical (no runtime secrets)"
	@echo "  make set-github-env      Push .env.github vars to GitHub development environment"
	@echo ""
	@echo "MCP endpoint: $(MCP_GATEWAY_URL)"

check-deps:
	@echo "Checking dependencies..."
	@docker --version > /dev/null 2>&1 || (echo "Error: Docker not found." && exit 1)
	@docker compose version > /dev/null 2>&1 || (echo "Error: Docker Compose not found." && exit 1)
	@docker network inspect avcd-local > /dev/null 2>&1 || (echo "Error: avcd-local network missing. Run conta-azul-mcp make dev first." && exit 1)
	@echo "All dependencies satisfied."

dev: check-deps
	@test -f $(ENV_FILE) || cp .env.example $(ENV_FILE)
	@echo "Starting MetaMCP gateway..."
	@echo "Endpoint: $(MCP_GATEWAY_URL)"
	$(COMPOSE) $(COMPOSE_FILES) up -d --build
	@echo ""
	@echo "Waiting for MetaMCP to be healthy..."
	@for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30; do \
		if docker inspect --format='{{.State.Health.Status}}' mcp-metamcp 2>/dev/null | grep -q healthy; then \
			echo "✓ MetaMCP (mcp-metamcp) is healthy"; \
			break; \
		fi; \
		if [ $$i -eq 30 ]; then \
			echo "✗ MetaMCP failed health check"; \
			$(COMPOSE) $(COMPOSE_FILES) logs --tail 40 metamcp; \
			exit 1; \
		fi; \
		echo "  Waiting... ($$i/30)"; \
		sleep 2; \
	done
	@$(MAKE) bootstrap
	@$(MAKE) health || true
	@echo ""
	@echo "MCP: $(MCP_GATEWAY_URL)"
	@echo "Logs: make dev-logs | Stop: make dev-down | Health: make health"

dev-down:
	$(COMPOSE) $(COMPOSE_FILES) down
	@echo "Gateway stopped."

dev-logs:
	$(COMPOSE) $(COMPOSE_FILES) logs -f metamcp

bootstrap:
	$(COMPOSE) $(COMPOSE_FILES) run --rm bootstrap

health:
	@echo "MetaMCP UI:"
	@curl -sf "http://localhost:$(METAMCP_PORT)/" > /dev/null 2>&1 && echo "  / OK" || echo "  / not responding"
	@echo "MCP initialize (unauthenticated — may 401 when OAuth enabled):"
	@RESPONSE=$$(curl -sS -w "\n%{http_code}" -X POST "$(MCP_GATEWAY_URL)" \
		-H 'Content-Type: application/json' \
		-H 'Accept: application/json, text/event-stream' \
		-d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"health","version":"1.0"}}}'); \
	CODE=$$(echo "$$RESPONSE" | tail -1); \
	BODY=$$(echo "$$RESPONSE" | sed '$$d'); \
	if echo "$$BODY" | grep -q protocolVersion; then \
		echo "  OK (HTTP $$CODE)"; \
	elif [ "$$CODE" = "401" ]; then \
		echo "  Auth enforced (401 — expected when enable_auth_oauth=true)"; \
	else \
		echo "  Failed (HTTP $$CODE): $$BODY" | head -c 200; \
		exit 1; \
	fi

inspector:
	@command -v npx > /dev/null 2>&1 || (echo "Error: npx not found." && exit 1)
	npx @modelcontextprotocol/inspector "$(MCP_GATEWAY_URL)" --transport http

test:
	npm test

test-unit:
	npm run test:unit

test-e2e:
	npm run test:e2e

infisical-check:
	@command -v infisical >/dev/null 2>&1 || (echo "❌ Infisical CLI not installed. Run: brew install infisical/get-cli/infisical" && exit 1)
	@test -f "$(INFISICAL_CREDENTIALS_FILE)" || test -n "$$INFISICAL_CLIENT_ID" || (echo "❌ Missing INFISICAL_CLIENT_ID/SECRET or $(INFISICAL_CREDENTIALS_FILE)" && exit 1)
	@echo "✓ Infisical CLI ready"

upload-secrets-dev: upload-secrets

bootstrap-deploy-secrets:
	@chmod +x scripts/bootstrap-deploy-secrets.sh
	@./scripts/bootstrap-deploy-secrets.sh

upload-secrets: infisical-check
	@chmod +x scripts/infisical-upload-env.sh
	@INFISICAL_API_URL="$(INFISICAL_API_URL)" \
	  INFISICAL_PROJECT_ID="$(INFISICAL_PROJECT_ID)" \
	  INFISICAL_SECRET_PATH="$(INFISICAL_SECRET_PATH)" \
	  INFISICAL_ENV="$(INFISICAL_ENV)" \
	  INFISICAL_PUSH_FILE="$(INFISICAL_PUSH_FILE)" \
	  INFISICAL_CREDENTIALS_FILE="$(INFISICAL_CREDENTIALS_FILE)" \
	  INFISICAL_SECRET_KEYS_FILE="$(INFISICAL_SECRET_KEYS_FILE)" \
	  ./scripts/infisical-upload-env.sh

validate-secrets:
	@chmod +x scripts/validate-infisical-deploy.sh
	@./scripts/validate-infisical-deploy.sh

set-github-env:
	@chmod +x scripts/set-github-env.sh
	@./scripts/set-github-env.sh development
