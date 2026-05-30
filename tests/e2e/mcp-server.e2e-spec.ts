// E2E Test: Refactored MCP Server - Business Goal: Minimal working Apollo MCP

const MCP_URL = "http://localhost:8001/mcp";

describe("E2E: Refactored MCP Server - Business Goal: Minimal working Apollo MCP", () => {
  it("should start MCP server and respond to initialization", async () => {
    // ARRANGE: Wait for server startup
    await new Promise((r) => setTimeout(r, 2000));

    // ACT: Initialize MCP session (requires proper Accept headers for SSE)
    const initResponse = await fetch(MCP_URL, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json, text/event-stream",
      },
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

    // ASSERT: Server responds with valid JSON-RPC response
    const initBody = await initResponse.text();
    expect(initBody).toContain("jsonrpc");
    expect(initBody).toContain("result");
    expect(initBody).toContain("Apollo MCP Server");
    expect(initBody).toContain("1.14.0");
    expect(initResponse.status).toBe(200);
  });

  it("should have MCP endpoint accessible on port 8001", async () => {
    // ARRANGE: Server should be running
    await new Promise((r) => setTimeout(r, 1000));

    // ACT: Make a simple request to verify endpoint is accessible
    try {
      const response = await fetch(MCP_URL, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json, text/event-stream",
        },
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

      // ASSERT: Response should be OK (200) or return valid JSON-RPC
      expect(response.status).toBe(200);
    } catch (error) {
      throw new Error(`MCP server not accessible on ${MCP_URL}: ${error}`);
    }
  });
});
