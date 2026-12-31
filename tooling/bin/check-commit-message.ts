// Refuses a malformed commit message. Run by the commit-msg hook and by CI with the path of a file that holds it.
import { readFileSync } from 'node:fs'
import { commitMessageProblems } from '../guards/commit-message.ts'

const [, , messageFile] = process.argv
if (!messageFile) throw new Error('Usage: check-commit-message.ts <message file>')

const message = readFileSync(messageFile, 'utf8')
const problems = commitMessageProblems(message)
if (problems.length > 0) {
  console.error(`This message is refused: ${message.trim().split('\n')[0]}\n- ${problems.join('\n- ')}`)
  process.exitCode = 1
}
