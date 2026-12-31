/** Text given to a command rather than run by it: here-documents and quoted strings with spaces. */
const QUOTED_TEXT = [
  /<<-?\s*(['"]?)(\w+)\1[\s\S]*?\n\s*\2\b/g,
  /@(['"])\r?\n[\s\S]*?\n\1@/g,
  /"[^"\n]*\s[^"]*"|'[^'\n]*\s[^']*'/g,
]

const SAME_COMMAND = '[^\\n;&|]*'
/** What goes between git and the command, such as `-C folder`: a branch or a file can have the name of one. */
const GIT_OPTIONS = '(?:\\s+-[cC]\\s+\\S+|\\s+-\\S+)*'
const END = '(?=[\\s;&|)]|$)'
const gitCommand = (name: string, rest: string) =>
  new RegExp(`\\bgit(?:\\.exe)?${GIT_OPTIONS}\\s+${name}\\b${SAME_COMMAND}${rest}`)

const SKIPS_HOOKS = 'The git hooks are not skipped. Fix what they report; if the check is wrong, tell the owner.'
const OWNER_MERGES = 'The owner approves and merges every pull request. Give them its link instead.'
const KEEPS_HISTORY = 'Pushed history is not rewritten. Add a new commit.'
const ONLY_PULL_REQUESTS = 'develop and main only change through a pull request. Push your branch and open one.'

const RULES: [pattern: RegExp, reason: string][] = [
  [/--no-verify\b/, SKIPS_HOOKS],
  [gitCommand('commit', '\\s-[a-zA-Z]*n'), SKIPS_HOOKS],
  [/core\.hookspath(=|[ \t]+(?!\d*[<>])(?=[^\s;&|)]))(?!\.githooks([\s;&|)]|$))/i, SKIPS_HOOKS],
  [/\bunset(-all)?\b[^\n;&|]*\score\.hookspath/i, SKIPS_HOOKS],
  [/\bgh\s+pr\s+merge\b|\/pulls\/\d+\/merge\b/, OWNER_MERGES],
  [/\bgh\s+pr\s+review\b[^\n;&|]*\s(--approve|-a)\b|event=APPROVE\b/, OWNER_MERGES],
  [gitCommand('push', `\\s(--force\\S*|-[a-zA-Z]*f[a-zA-Z]*|\\+\\S+)${END}`), KEEPS_HISTORY],
  [gitCommand('push', `[\\s:+](refs/heads/)?(develop|main)${END}`), ONLY_PULL_REQUESTS],
]

/** Looked for before the texts are taken out: a mutation of GraphQL is always one of them, and it is run. */
const MERGES_BY_GRAPHQL = /\bgh\s+api\s+graphql\b[\s\S]*\b(mergePullRequest|enablePullRequestAutoMerge)\b/

/** Why a shell command is not allowed here, or undefined. A reminder for Claude, not a security barrier. */
export const whyForbidden = (command: string): string | undefined => {
  if (MERGES_BY_GRAPHQL.test(command)) return OWNER_MERGES
  const withoutText = QUOTED_TEXT.reduce((text, pattern) => text.replace(pattern, '""'), command)
  return RULES.find(([pattern]) => pattern.test(withoutText))?.[1]
}
