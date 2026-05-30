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

# 2. Build and start MCP server
cd ../mcp && make dev
```

The MCP server will be available at:
- MCP endpoint: http://localhost:8001/mcp

### Available Make Commands

```bash
make dev          # Start MCP server
make dev-build    # Build and start from scratch
make dev-down     # Stop MCP server
make dev-logs     # View MCP server logs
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

## Git Branches

| Branch | Purpose |
|--------|---------|
| `main` | Current simplified Apollo MCP Server (this branch) |
| `mcp-full` | Full-featured version with CI/CD, comprehensive tests, deployment configs |
| `mcp-app` | Original Node.js MCP server with org-chart |

To restore CI/CD workflows or deployment configurations:
```bash
git checkout mcp-full
# Copy needed files from that branch
```
