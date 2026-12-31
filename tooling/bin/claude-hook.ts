// Entry of Claude Code's hooks (.claude/settings.json). Exit code 2 refuses the action and shows the reason to Claude.
import { readFileSync } from 'node:fs'
import { whyForbidden } from '../guards/forbidden-command.ts'

const REFUSED = 2
const STANDARD_INPUT = 0

/** What Claude Code sends before running a command; only the field used here. */
interface HookInput {
  tool_input?: { command?: string }
}

const input = JSON.parse(readFileSync(STANDARD_INPUT, 'utf8')) as HookInput
const reason = whyForbidden(input.tool_input?.command ?? '')
if (reason) {
  console.error(reason)
  process.exitCode = REFUSED
}
