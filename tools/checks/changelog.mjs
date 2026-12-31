// How CHANGELOG.md is read: one entry for each version and language, under a heading such as
// "## [0.5.1] - 2026-12-02" or "## [0.5.1] - 2026-12-02 (Español)".
export const CHANGELOG_FILE = 'CHANGELOG.md';
export const SPANISH_MARKER = '(Español)';

const ENTRY_HEADING = /^## \[([^\]]+)\] - \d{4}-\d{2}-\d{2}(.*)$/;
/** The addresses of the versions, at the end of the file. They belong to no entry. */
const LINK_DEFINITION = /^\[[^\]]+\]: /;

/** The packager uploads as a beta what has that word in its tag, and as a release everything else. */
const VERSION = /^\d+\.\d+\.\d+(-beta\.\d+)?$/;

/** Whether a version is written as the packager needs it: 0.5.1, or 0.5.1-beta.2 for a beta. */
export const isVersion = (text) => VERSION.test(text);

/** Every entry in the order of the file, each with its own text, heading included. */
export function readEntries(changelog) {
    const entries = [];
    for (const line of changelog.split(/\r?\n/)) {
        const heading = line.match(ENTRY_HEADING);
        if (heading) {
            entries.push({ version: heading[1], isSpanish: heading[2].includes(SPANISH_MARKER), lines: [] });
        }
        if (entries.length > 0 && !LINK_DEFINITION.test(line)) {
            entries.at(-1).lines.push(line);
        }
    }
    return entries.map(({ lines, ...entry }) => ({ ...entry, text: lines.join('\n').trim() }));
}

/** The notes of one version as players read them: English first, then Spanish. */
export function notesOf(changelog, version) {
    const entries = readEntries(changelog).filter((entry) => entry.version === version);
    const english = entries.find((entry) => !entry.isSpanish);
    const spanish = entries.find((entry) => entry.isSpanish);
    if (!english || !spanish) {
        throw new Error(`${CHANGELOG_FILE}: ${version} has no entry in ${english ? 'Spanish' : 'English'}.`);
    }
    return `${english.text}\n\n${spanish.text}\n`;
}
