import { execSync } from 'child_process';
import * as fs from 'fs';
import * as path from 'path';
import * as yaml from 'js-yaml';

// Helper to check if directory exists
const dirExists = (dirPath: string): boolean => {
  try {
    return fs.statSync(dirPath).isDirectory();
  } catch {
    return false;
  }
};

// Helper to check if file exists
const fileExists = (filePath: string): boolean => {
  try {
    return fs.statSync(filePath).isFile();
  } catch {
    return false;
  }
};

// Helper to parse Makefile and check for targets
const hasMakefileTarget = (makefilePath: string, target: string): boolean => {
  try {
    const content = fs.readFileSync(makefilePath, 'utf-8');
    const targetPattern = new RegExp(`^${target}:`, 'm');
    return targetPattern.test(content);
  } catch {
    return false;
  }
};

describe('Phase 2: Migration - Replace Contents with Apollo MCP', () => {
  describe('Branch Verification', () => {
    it('GivenCurrentBranch_WhenChecking_ThenOnMigrateToApolloMcpBranch', () => {
      const currentBranch = execSync('git branch --show-current', { encoding: 'utf-8' }).trim();
      expect(currentBranch).toBe('migrate-to-apollo-mcp');
    });
  });

  describe('Apollo MCP Server Directory Structure', () => {
    it('GivenApolloMcpSource_WhenChecking_ThenApolloMcpServerDirectoryExists', () => {
      expect(dirExists('./apollo-mcp-server')).toBe(true);
    });

    it('GivenApolloMcpSource_WhenChecking_ThenCargoTomlExists', () => {
      expect(fileExists('./apollo-mcp-server/Cargo.toml')).toBe(true);
    });
  });

  describe('Configuration Files', () => {
    it('GivenValidConfig_WhenChecking_ThenConfigDirectoryExists', () => {
      expect(dirExists('./config')).toBe(true);
    });

    it('GivenValidConfig_WhenParsingMcpYaml_ThenFileExists', () => {
      expect(fileExists('./config/mcp.yaml')).toBe(true);
    });

    it('GivenValidConfig_WhenParsingMcpYaml_ThenEndpointIsAvcdApi', () => {
      const content = fs.readFileSync('./config/mcp.yaml', 'utf-8');
      const config = yaml.load(content) as any;
      expect(config.endpoint).toBe('http://api:8000/graphql');
    });
  });

  describe('Docker Compose Configuration', () => {
    it('GivenDockerCompose_WhenChecking_ThenDockerComposeYmlExists', () => {
      expect(fileExists('./docker-compose.yml')).toBe(true);
    });

    it('GivenDockerCompose_WhenChecking_ThenUsesPort8001', () => {
      const content = fs.readFileSync('./docker-compose.yml', 'utf-8');
      expect(content).toContain('8001:8001');
    });

    it('GivenE2eCompose_WhenChecking_ThenDockerComposeE2eYmlExists', () => {
      expect(fileExists('./docker-compose.e2e.yml')).toBe(true);
    });

    it('GivenE2eCompose_WhenChecking_ThenServiceConfiguredForPort8001', () => {
      const content = fs.readFileSync('./docker-compose.e2e.yml', 'utf-8');
      expect(content).toContain('8001:8001');
    });
  });

  describe('Operations Directory', () => {
    it('GivenOperationsDirectory_WhenChecking_ThenOperationsDirectoryExists', () => {
      expect(dirExists('./operations')).toBe(true);
    });

    it('GivenOperationsDirectory_WhenChecking_ThenContainsGraphQLFiles', () => {
      const files = fs.readdirSync('./operations');
      const graphqlFiles = files.filter(f => f.endsWith('.graphql'));
      expect(graphqlFiles.length).toBeGreaterThanOrEqual(5);
    });
  });

  describe('Schema File', () => {
    it('GivenSchema_WhenChecking_ThenSchemaGraphqlExists', () => {
      expect(fileExists('./schema.graphql')).toBe(true);
    });
  });

  describe('Documentation Files', () => {
    it('GivenDocs_WhenChecking_ThenDocsDirectoryExists', () => {
      expect(dirExists('./docs')).toBe(true);
    });

    it('GivenReadme_WhenChecking_ThenReadmeMdExists', () => {
      expect(fileExists('./README.md')).toBe(true);
    });
  });

  describe('Minimal Makefile', () => {
    it('GivenMinimalMakefile_WhenParsing_ThenDevTargetExists', () => {
      expect(hasMakefileTarget('./Makefile', 'dev')).toBe(true);
    });

    it('GivenMinimalMakefile_WhenParsing_ThenTestTargetExists', () => {
      expect(hasMakefileTarget('./Makefile', 'test')).toBe(true);
    });

    it('GivenMinimalMakefile_WhenParsing_ThenTestUnitTargetExists', () => {
      expect(hasMakefileTarget('./Makefile', 'test-unit')).toBe(true);
    });

    it('GivenMinimalMakefile_WhenParsing_ThenTestE2eTargetExists', () => {
      expect(hasMakefileTarget('./Makefile', 'test-e2e')).toBe(true);
    });
  });

  describe('Test Infrastructure', () => {
    it('GivenPackageJson_WhenChecking_ThenPackageJsonExists', () => {
      expect(fileExists('./package.json')).toBe(true);
    });

    it('GivenJestConfig_WhenChecking_ThenJestConfigJsExists', () => {
      expect(fileExists('./jest.config.js')).toBe(true);
    });
  });
});
