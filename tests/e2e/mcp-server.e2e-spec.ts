// E2E Test: Refactored MCP Server - Business Goal: Minimal working Apollo MCP

const MCP_URL = "http://localhost:8001/mcp";

describe("E2E: Refactored MCP Server - Business Goal: Minimal working Apollo MCP", () => {
  it("should start MCP server and expose GraphQL tools", async () => {
    // ARRANGE: Wait for server startup
    await new Promise((r) => setTimeout(r, 2000));

    // ACT: Initialize MCP session
    const initResponse = await fetch(MCP_URL, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        jsonrpc: "2.0",
        id: 1,
        method: "initialize",
        params: {
          protocolVersion: "2024-11-05",
          capabilities: {},
          clientInfo: { name: "test-client", version: "1.0.0" },
        },
      }),
    });
    expect(initResponse.ok).toBe(true);

    // List available tools
    const toolsResponse = await fetch(MCP_URL, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        jsonrpc: "2.0",
        id: 2,
        method: "tools/list",
        params: {},
      }),
    });
    expect(toolsResponse.ok).toBe(true);
    const toolsResult = await toolsResponse.json();

    // ASSERT: Verify expected tools are exposed
    const toolNames = toolsResult.result.tools.map((t: any) => t.name);
    expect(toolNames).toContain("GetUsers");
    expect(toolNames).toContain("GetEmployees");
    expect(toolNames).toContain("GetOrganizations");
    expect(toolNames).toContain("GetStores");
    expect(toolNames).toContain("GetFinanceSummary");
    expect(toolNames).toContain("CreateUser");
    expect(toolNames).toContain("CreateEmployee");
    expect(toolNames).toContain("CreateOrganization");
    expect(toolNames).toContain("CreateStore");
    expect(toolNames).toContain("DistributeTips");
    expect(toolNames).toContain("introspect");
    expect(toolNames).toContain("execute");
    expect(toolNames.length).toBeGreaterThanOrEqual(12);
  });
});
