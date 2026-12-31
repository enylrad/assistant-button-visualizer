import assert from 'node:assert/strict'
import { describe, test } from 'node:test'
import { commitMessageProblems } from './commit-message.ts'

const LONGEST = `feat: ${'a'.repeat(66)}`

describe('commit messages', () => {
  const accepted = [
    'feat(search): show the last words that were looked for',
    'fix!: keep the list when the phone is turned',
    'chore(release): 0.2.0',
    "Merge branch 'develop' into feature/search",
    `Merge remote-tracking branch 'origin/develop' into feature/${'a'.repeat(30)}`,
    'docs: describe the release flow\n\nWhy, in the body.',
    '# Written by git\nfeat: draw the list\n# Co-authored-by: lines git shows are not part of it\n',
    'docs: say why commits carry no co-authored-by: lines',
    'Revert "feat: draw the list"',
    'Reapply "feat: draw the list"',
    'amend! feat: draw the list',
    LONGEST,
    `${LONGEST} (#57)`,
  ]
  for (const message of accepted) {
    test(`accepts ${JSON.stringify(message)}`, () => assert.deepEqual(commitMessageProblems(message), []))
  }

  const refused: [message: string, reason: string][] = [
    ['', 'type(scope): summary'],
    ['Draw the list', 'type(scope): summary'],
    ['feat: Draw the list', 'type(scope): summary'],
    ['feat(search): draw the list.', 'type(scope): summary'],
    ['update: draw the list', 'type(scope): summary'],
    ['Last Merge of the day', 'type(scope): summary'],
    ['fixes #12', 'type(scope): summary'],
    ['Merge the two lists into one', 'type(scope): summary'],
    ['# only a comment', 'type(scope): summary'],
    [`${LONGEST}a`, 'longer than 72'],
    [`${LONGEST}a (#57)`, 'longer than 72'],
    ['feat: draw the list\n\nCo-Authored-By: Someone <someone@example.com>', 'attribution'],
    ['feat: draw the list\n\nGenerated with the help of Claude', 'attribution'],
    ['feat: draw the list\n\nClaude-Session: https://example.org/1', 'attribution'],
  ]
  for (const [message, reason] of refused) {
    test(`refuses ${JSON.stringify(message)}`, () => {
      const problems = commitMessageProblems(message)
      assert.equal(problems.length, 1)
      assert.ok(problems[0]?.includes(reason), problems[0])
    })
  }
})
