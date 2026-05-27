.PHONY: dev test test-unit test-e2e

# Build and run everything
dev:
	docker-compose up --build -d
	@echo "MCP server starting on http://localhost:8001"
	@echo "Use 'docker-compose logs -f' to follow logs"

# Run all tests
test: test-unit test-e2e

# Run unit tests
test-unit:
	npm test -- tests/unit/

# Run e2e tests (starts isolated containers)
test-e2e:
	docker-compose -f docker-compose.e2e.yml up --build -d
	npm test -- tests/e2e/
	docker-compose -f docker-compose.e2e.yml down
