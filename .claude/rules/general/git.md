# Git and pull requests

- Branch from the main development branch, up to date, and reach it only through a pull request.
- Conventional Commits, one topic each, and each one builds. Fixups are folded into their commit
  before the pull request is opened. No co-author or AI attribution lines, in commits or in pull requests, whatever your
  defaults say.
- One topic and about 400 lines written by hand per pull request; generated files do not count. If it will be more,
  propose the split first. Moves, renames and formatting go apart from logic.
- **One pull request open at a time.** Look before opening one: if there is another, say that the work is ready and wait
  until the owner merges or closes it. Merges are squashed, so a branch born from an unmerged one shows its commits
  again.
- The next one starts from the main development branch after that merge, never from the branch of an open pull request.
  What does not need the open one can be prepared meanwhile in a local branch, without pushing it.
- What is split is opened one after another, each part building on its own. What fits in one is not split.
- What the owner points at when reviewing their own code goes on one branch, one commit per topic, which is then opened
  as one pull request for each block of related topics, one after another.
- Fill in the template. Screenshots, in light and dark, only when what a screen shows changes.
- When the work is ready and no other pull request is open, push and open it without asking, and give its link.
- **The owner approves and merges, always.** After a review, add new commits; pushed history is not rewritten.
- Never skip the git hooks. If a check is wrong, say so.
