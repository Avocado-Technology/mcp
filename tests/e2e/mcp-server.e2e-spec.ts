// E2E Test: Apollo MCP Server - Business Goal: Expose AVCD GraphQL API as MCP tools

const MCP_URL = 'http://localhost:8001/mcp';
const API_HEALTH_URL = 'http://localhost:8000/health';

describe('E2E: Apollo MCP Server - Business Goal: Expose AVCD GraphQL API as MCP tools', () => {
  
  it('should start MCP server and list all GraphQL tools when AVCD API is healthy', async () => {
    // ARRANGE: Verify AVCD API is running
    const apiHealth = await fetch(API_HEALTH_URL);
    expect(apiHealth.ok).toBe(true);
    
    // ACT: Initialize MCP session and list tools
    const initResponse = await fetch(MCP_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        jsonrpc: '2.0',
        id: 1,
        method: 'initialize',
        params: {
          protocolVersion: '2024-11-05',
          capabilities: {},
          clientInfo: { name: 'test-client', version: '1.0.0' }
        }
      })
    });
    expect(initResponse.ok).toBe(true);
    const initResult = await initResponse.json();
    expect(initResult.result).toBeDefined();
    
    // List available tools
    const toolsResponse = await fetch(MCP_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        jsonrpc: '2.0',
        id: 2,
        method: 'tools/list',
        params: {}
      })
    });
    expect(toolsResponse.ok).toBe(true);
    const toolsResult = await toolsResponse.json();
    
    // ASSERT: Verify expected tools are exposed
    const toolNames = toolsResult.result.tools.map((t: any) => t.name);
    expect(toolNames).toContain('GetUsers');
    expect(toolNames).toContain('GetEmployees');
    expect(toolNames).toContain('GetOrganizations');
    expect(toolNames).toContain('GetStores');
    expect(toolNames).toContain('GetFinanceSummary');
    expect(toolNames).toContain('CreateUser');
    expect(toolNames).toContain('CreateEmployee');
    expect(toolNames).toContain('CreateOrganization');
    expect(toolNames).toContain('CreateStore');
    expect(toolNames).toContain('DistributeTips');
    expect(toolNames).toContain('introspect');
    expect(toolNames).toContain('execute');
    expect(toolNames.length).toBeGreaterThanOrEqual(12);
    
    // ACT: Execute a GraphQL query via MCP tool
    const executeResponse = await fetch(MCP_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        jsonrpc: '2.0',
        id: 3,
        method: 'tools/call',
        params: {
          name: 'GetOrganizations',
          arguments: {}
        }
      })
    });
    expect(executeResponse.ok).toBe(true);
    const executeResult = await executeResponse.json();
    
    // ASSERT: Verify query execution succeeded
    expect(executeResult.result).toBeDefined();
    expect(executeResult.result.content).toBeDefined();
    expect(executeResult.error).toBeUndefined();
  });
  
  it('should handle invalid tool names gracefully', async () => {
    const response = await fetch(MCP_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        jsonrpc: '2.0',
        id: 4,
        method: 'tools/call',
        params: {
          name: 'NonExistentTool',
          arguments: {}
        }
      })
    });
    const result = await response.json();
    expect(result.error).toBeDefined();
    expect(result.error.code).toBe(-32601); // Method not found
  });
});
