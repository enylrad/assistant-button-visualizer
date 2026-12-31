const TYPES = 'feat|fix|docs|refactor|perf|test|build|ci|chore|revert'
const SUBJECT = new RegExp(`^(${TYPES})(\\([a-z0-9-]+\\))?!?: [a-z0-9\`"].*[^.]$`)
const SUBJECT_MAX_LENGTH = 72
/** What GitHub adds to the subject of a squash merge, such as ` (#57)`; it does not count towards the length. */
const PULL_REQUEST_NUMBER = / \(#\d+\)$/
/** Subjects git and GitHub write by themselves. */
const GENERATED =
  /^(Merge ((remote-tracking )?branch(es)?|tag|commit|pull request) |Revert "|Reapply "|(fixup|squash|amend)! )/
const ATTRIBUTION = /^(co-authored-by|claude-session):|generated with .*claude/im

/** What is wrong with a commit message; nothing when it can be used. */
export const commitMessageProblems = (message: string): string[] => {
  const written = message.replace(/^#.*$/gm, '').trim()
  const subject = written.split('\n')[0] ?? ''
  const problems: string[] = []
  if (!GENERATED.test(subject)) {
    if (!SUBJECT.test(subject)) {
      problems.push(
        `The subject must read "type(scope): summary", in lower case and without a final dot. Types: ${TYPES}`,
      )
    }
    if (subject.replace(PULL_REQUEST_NUMBER, '').length > SUBJECT_MAX_LENGTH) {
      problems.push(`The subject is longer than ${SUBJECT_MAX_LENGTH} characters.`)
    }
  }
  if (ATTRIBUTION.test(written)) problems.push('Commits carry no co-author or AI attribution lines.')
  return problems
}
