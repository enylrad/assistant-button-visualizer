// Leaves in CHANGELOG.md only the notes of the version in the TOC.
//
// The packager publishes that whole file as the notes of the version, and players want what is new, not the history.
// CI runs this on its own copy, right before packaging. The file in the repository keeps every version.
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { CHANGELOG_FILE, notesOf } from './checks/changelog.mjs';
import { readText, readTocVersion, repositoryRoot } from './checks/lib.mjs';

if (!process.env.CI) {
    console.error(`release-notes: this overwrites ${CHANGELOG_FILE}, so it only runs in CI.`);
    process.exit(1);
}

const notes = notesOf(readText(CHANGELOG_FILE), readTocVersion());
writeFileSync(join(repositoryRoot, CHANGELOG_FILE), notes);
console.log(notes);
