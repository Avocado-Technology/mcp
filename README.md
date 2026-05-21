# AVCD GraphQL MCP Server (100% Open Source)

Open-source Apollo MCP Server exposing the AVCD GraphQL API as Model Context Protocol tools.
NO Apollo GraphOS or paid services required - everything runs locally and is fully self-hosted.

## Quick Start

### Prerequisites

- Docker and Docker Compose
- Rust/Cargo (to build MCP server from source)
- AVCD API running locally (port 8000)
- Node.js 18+ (for MCP Inspector)

### Build and Start

```bash
# 1. Start AVCD API (if not already running)
cd ../api && docker-compose up -d

# 2. Build and start MCP server stack
cd ../graphql-mcp && make dev
```

The MCP server will be available at:
- MCP endpoint: http://localhost:8001/mcp
- GraphQL Router: http://localhost:4000

### Available Make Commands

```bash
make dev          # Start full development stack
make dev-build    # Build and start from scratch
make dev-down     # Stop all services
make dev-logs     # View service logs
make dev-clean    # Stop and remove everything
make introspect   # Introspect AVCD GraphQL schema using Rover
make inspector    # Launch MCP Inspector to test tools
make health       # Check if services are running
make help         # Show all available commands
```

## Open Source Components

| Component | License | Source |
|-----------|---------|--------|
| Apollo MCP Server | MIT | https://github.com/apollographql/apollo-mcp-server |
| Apollo Router | Elastic License 2.0 | https://github.com/apollographql/router |

## Available MCP Tools

### Queries
- GetUsers - List all users
- GetEmployees - List all employees
- GetOrganizations - List all organizations
- GetStores - List stores for an organization
- GetFinanceSummary - Financial summary for date range

### Mutations
- CreateUser - Create a new user
- CreateEmployee - Create an employee
- CreateOrganization - Create an organization
- CreateStore - Create a store
- DistributeTips - Distribute tips to employees
