// Refuses a version that the TOC, the changelog and the tag do not agree on.
//
// The TOC version is what players see in the options, the top entry of the changelog is what CurseForge shows as
// the notes of the file, and the tag is what publishes. Any of them left behind ships wrong and cannot be taken
// back. The notes are for players, so every version has them in English and in Spanish.
import { CHANGELOG_FILE, SPANISH_MARKER, isVersion, readEntries } from './changelog.mjs';
import { TOC_FILE, createReport, readText, readTocVersion } from './lib.mjs';

/** The project of CurseForge. Without it the packager leaves CurseForge out and says nothing. */
const PROJECT_LINE = /^## X-Curse-Project-ID: \d+\s*$/m;

const TAG_PREFIX = 'v';

const report = createReport('release');

const tocVersion = readTocVersion();
if (!tocVersion) {
    report.problem(`${TOC_FILE}: "## Version:" is missing.`);
} else if (!isVersion(tocVersion)) {
    report.problem(`${TOC_FILE}: the version "${tocVersion}" is neither three numbers, such as 0.5.1, nor a beta of them, such as 0.5.1-beta.2.`);
}

const allEntries = readEntries(readText(CHANGELOG_FILE));
const newest = allEntries[0];
if (!newest) {
    report.problem(`${CHANGELOG_FILE}: no "## [version] - date" heading was found.`);
} else if (tocVersion && newest.version !== tocVersion) {
    report.problem(`${CHANGELOG_FILE}: its newest entry is ${newest.version}, but ${TOC_FILE} says ${tocVersion}.`);
} else {
    const entries = allEntries.filter((entry) => entry.version === newest.version);
    if (!entries.some((entry) => !entry.isSpanish)) {
        report.problem(`${CHANGELOG_FILE}: ${newest.version} has no entry in English.`);
    }
    if (!entries.some((entry) => entry.isSpanish)) {
        report.problem(`${CHANGELOG_FILE}: ${newest.version} has no entry in Spanish, marked "${SPANISH_MARKER}".`);
    }
}

// GitHub Actions sets these when the workflow runs for a tag.
const tag = process.env.GITHUB_REF_TYPE === 'tag' ? process.env.GITHUB_REF_NAME : undefined;
if (tag !== undefined && tocVersion && tag !== TAG_PREFIX + tocVersion) {
    report.problem(`the tag is ${tag}, but ${TOC_FILE} says ${tocVersion}: the tag must be ${TAG_PREFIX}${tocVersion}.`);
}
if (tag !== undefined && !PROJECT_LINE.test(readText(TOC_FILE))) {
    report.problem(`${TOC_FILE}: "## X-Curse-Project-ID:" is missing, so nothing would reach CurseForge.`);
}

report.finish(`${tocVersion} in ${TOC_FILE} and ${CHANGELOG_FILE}${tag === undefined ? '' : `, and in the tag ${tag}`}.`);
