.PHONY: help dev dev-build dev-down dev-logs dev-clean inspector introspect health check-deps

help:
	@echo "AVCD GraphQL MCP Server - Open Source Development Commands"
	@echo ""
	@echo "Available commands:"
	@echo "  make dev          - Start the MCP server"
	@echo "  make dev-build    - Build and start from scratch"
	@echo "  make dev-down     - Stop the MCP server"
	@echo "  make dev-logs     - Follow MCP server logs"
	@echo "  make dev-clean    - Stop and remove containers, volumes, and images"
	@echo "  make introspect   - Introspect AVCD GraphQL schema using Rover"
	@echo "  make inspector    - Launch MCP Inspector to test tools"
	@echo "  make health       - Check if services are running"
	@echo "  make check-deps   - Check if all dependencies are installed"
	@echo "  make help         - Show this help message"

check-deps:
	@echo "Checking dependencies..."
	@docker --version > /dev/null 2>&1 || (echo "Error: Docker not found." && exit 1)
	@docker-compose --version > /dev/null 2>&1 || (echo "Error: Docker Compose not found." && exit 1)
	@test -d apollo-mcp-server || (echo "Error: apollo-mcp-server not found." && exit 1)
	@echo "All dependencies satisfied!"

dev: check-deps
	@echo "Starting AVCD MCP Server..."
	@echo "MCP Server will be available at: http://localhost:8001/mcp"
	docker-compose up --build -d
	@sleep 2
	@echo "Waiting for service to be healthy..."
	@sleep 5
	@docker-compose ps
	@echo "MCP Server is ready! Use 'make inspector' to test MCP tools."

dev-build:
	@echo "Building AVCD MCP Server from scratch..."
	cd apollo-mcp-server && cargo build --release
	docker-compose down --rmi local 2>/dev/null || true
	docker-compose build --no-cache
	docker-compose up -d
	@echo "Build complete! MCP Server starting..."

dev-down:
	@echo "Stopping MCP server..."
	docker-compose down
	@echo "MCP server stopped."

dev-logs:
	@echo "Following logs (press Ctrl+C to exit)..."
	docker-compose logs -f

dev-clean:
	@echo "Stopping and cleaning all containers, volumes, and images..."
	docker-compose down -v --rmi local --remove-orphans
	@echo "Cleanup complete."

introspect:
	@echo "Introspecting AVCD GraphQL schema..."
	@which rover > /dev/null 2>&1 || (echo "Error: Rover CLI not found." && exit 1)
	rover graph introspect http://localhost:8000/graphql > schema.graphql
	@echo "Schema saved to schema.graphql"

inspector:
	@echo "Launching MCP Inspector..."
	@which npx > /dev/null 2>&1 || (echo "Error: npx not found." && exit 1)
	npx @modelcontextprotocol/inspector http://127.0.0.1:8001/mcp --transport http

health:
	@echo "Checking service health..."
	@echo "MCP Server (port 8001):"
	@curl -s http://localhost:8001/mcp > /dev/null 2>&1 && echo "  OK" || echo "  Not responding"
	@echo "AVCD API (port 8000):"
	@curl -s http://localhost:8000/health > /dev/null 2>&1 && echo "  OK" || echo "  Not responding"
