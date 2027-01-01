<!-- Reviewable in one sitting: one topic, about 400 lines written by hand. Delete the sections that do not apply. -->

## What and why

<!-- What changes, and the goal behind it. Link the issue or the previous pull request, if any. -->

## How to review

<!-- Where to start, which commits are mechanical (moves, renames, formatting), what needs a closer look. -->

## Done when

<!-- What had to be true, point by point, with how each one was checked. The hooks already run the checks: say what
else was tried. -->

## Tried in the game

<!-- What was tried in Retail, and with which specialization. "Not tried" is a valid answer: say so, and what should be
tried. -->

## Not checked

<!-- What was not tried, and why. "Nothing" is a valid answer only if it is true. -->

## Screenshots

<!-- Recommended, not required, when the interface changes: they make the review quicker. With made-up
names. "Before" only if it already existed. Delete this section otherwise. -->

| Before | After |
| --- | --- |
| | |

## User-facing change

<!-- One line for the release notes, as a player would say it, or "None". -->

## What comes next

<!-- Only if this is one part of something bigger: which one, and what is left to open once it is merged. -->

## Checklist

- [ ] One topic, about 400 lines written by hand at most
- [ ] Every commit is one topic, and builds
- [ ] The tests fail if the behavior breaks
- [ ] I read the whole diff as if somebody else had written it
- [ ] No data of a real person, also in the screenshots: no real character or friend names
- [ ] Every new text is in all the languages of `Locales/`
- [ ] Data saved by earlier versions still loads, or nothing that is saved changed
- [ ] The README and the other documents say what is true now
