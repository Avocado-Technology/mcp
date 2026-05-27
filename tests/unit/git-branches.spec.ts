import { execSync } from 'child_process';

describe('Phase 1: Git Branch Setup', () => {
  it('GivenCleanWorkingDirectory_WhenCheckingStatus_ThenNoUncommittedChanges', () => {
    const status = execSync('git status --porcelain', { encoding: 'utf-8' });
    expect(status.trim()).toBe('');
  });

  it('GivenMcpAppBranch_WhenCheckingRemote_ThenBranchExistsOnOrigin', () => {
    const branches = execSync('git ls-remote --heads origin mcp-app', { encoding: 'utf-8' });
    expect(branches).toContain('mcp-app');
  });

  it('GivenMigrateBranch_WhenCheckingRemote_ThenBranchExistsOnOrigin', () => {
    const branches = execSync('git ls-remote --heads origin migrate-to-apollo-mcp', { encoding: 'utf-8' });
    expect(branches).toContain('migrate-to-apollo-mcp');
  });

  it('GivenCurrentBranch_WhenCheckingOut_ThenOnMigrateToApolloMcpBranch', () => {
    const currentBranch = execSync('git branch --show-current', { encoding: 'utf-8' }).trim();
    expect(currentBranch).toBe('migrate-to-apollo-mcp');
  });
});
