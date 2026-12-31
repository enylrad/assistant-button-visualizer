import assert from 'node:assert/strict'
import { spawnSync } from 'node:child_process'
import { join } from 'node:path'
import { describe, test } from 'node:test'
import { whyForbidden } from './forbidden-command.ts'

const HOOKS = 'hooks are not skipped'
const OWNER = 'owner approves and merges'
const HISTORY = 'history is not rewritten'
const PULL_REQUEST = 'only change through a pull request'

const assertRefused = (command: string, reason: string) => assert.ok(whyForbidden(command)?.includes(reason))

describe('commands Claude does not run', () => {
  const refused: [command: string, reason: string][] = [
    ['git commit --no-verify -m "feat: x"', HOOKS],
    ['git commit "--no-verify"', HOOKS],
    ['git commit -nm x', HOOKS],
    ['git commit -an', HOOKS],
    ['git -c core.hooksPath=/dev/null commit', HOOKS],
    ['git config core.hooksPath  elsewhere', HOOKS],
    ['git config --unset core.hooksPath', HOOKS],
    ['git config --unset-all  core.hookspath', HOOKS],
    ['gh pr merge 3 --squash', OWNER],
    ['gh  pr  merge 3', OWNER],
    ['gh pr review 3 --approve', OWNER],
    ['gh pr review -a 3', OWNER],
    ['gh api -X PUT repos/owner/name/pulls/34/merge', OWNER],
    ['gh api repos/owner/name/pulls/3/reviews -f event=APPROVE', OWNER],
    ['git push --force', HISTORY],
    ['git push --force-with-lease origin feature/search', HISTORY],
    ['git push -fu origin feature/search', HISTORY],
    ['git push -uf origin feature/search', HISTORY],
    ['git push origin develop', PULL_REQUEST],
    ['git push origin feature/search:main', PULL_REQUEST],
    ['git push origin HEAD:refs/heads/main', PULL_REQUEST],
    ['git push origin develop --tags', PULL_REQUEST],
    ['git push origin develop; git status', PULL_REQUEST],
    ['git push -f; git status', HISTORY],
    ['git push origin +feature/search', HISTORY],
    ['git config unset core.hooksPath', HOOKS],
    ["gh api graphql -f query='mutation { mergePullRequest(input: {}) { clientMutationId } }'", OWNER],
  ]
  for (const [command, reason] of refused) test(`refuses ${command}`, () => assertRefused(command, reason))

  const allowed = [
    '',
    'git commit --amend --no-edit',
    'git config core.hooksPath .githooks',
    'git config --get core.hooksPath; git status',
    'git push -u origin feature/main-list',
    'git push origin develop-notes',
    'git push origin v0.2.0\ngit checkout develop',
    'gh pr create --base main --head develop',
    'git switch develop && git pull',
    'git commit -m x && git log -n 3',
    'git commit -m x; git log -n 3',
    'git commit -m x | tail -n 3',
    'git commit -m x\ngit log -n 3',
    'gh pr review 3 --comment',
    'gh pr review 3 --comment; ls -a',
    'gh pr view 3',
    'git add -f notes.txt',
  ]
  for (const command of allowed) {
    test(`allows ${JSON.stringify(command)}`, () => assert.equal(whyForbidden(command), undefined))
  }

  /** Ways of giving a text to a command; what it says is not run. */
  const texts: [name: string, quote: (text: string) => string][] = [
    ['double quotes', (text) => `echo "never ${text}"`],
    ['single quotes', (text) => `echo 'never ${text}'`],
    ['a here-document', (text) => `cat <<EOF\nnever\n${text}\nEOF`],
    ['a quoted here-document', (text) => `cat << 'END_1'\nnever\n${text}\nEND_1`],
    ['an indented here-document', (text) => `cat <<-"EOF"\n\t${text}\n\t\tEOF`],
    ['a PowerShell here-string', (text) => `echo @'\nit's never\n${text}\n'@`],
    ['a PowerShell here-string with Windows lines', (text) => `echo @"\r\nnever\r\n${text}\r\n"@`],
  ]
  for (const [name, quote] of texts) {
    test(`tells what is run from what is written in ${name}`, () => {
      assert.equal(whyForbidden(quote('gh pr merge 3')), undefined)
      assertRefused(`${quote('something')}\ngh pr merge 3`, OWNER)
    })
  }
})

describe("the program behind Claude Code's hook", () => {
  const exitCode = (toolInput: object) =>
    spawnSync(process.execPath, [join(import.meta.dirname, '../bin/claude-hook.ts')], {
      input: JSON.stringify({ tool_input: toolInput }),
    }).status

  test('refuses with exit code 2, the one Claude Code obeys', () => {
    assert.equal(exitCode({ command: 'gh pr merge 3' }), 2)
  })

  test('lets the rest go on', () => {
    assert.equal(exitCode({ command: 'git status' }), 0)
    assert.equal(exitCode({}), 0)
  })
})
