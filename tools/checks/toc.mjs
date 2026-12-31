// Refuses a TOC that names a file that is not there, misses one that is, or loads the addon in the wrong order.
//
// The game skips a file it cannot find without a word, and Windows forgives a wrong letter case that macOS and
// Linux do not.
import { readdirSync } from 'node:fs';
import { join } from 'node:path';
import { ADDON_NAME, TOC_FILE, createReport, listFiles, readText, repositoryRoot } from './lib.mjs';

/** The namespace and the event bus: everything else needs them. */
const FIRST_LUA_FILE = 'Core/Core.lua';
/** The bootstrap: it starts the modules, so all of them must be loaded before. */
const LAST_LUA_FILE = `${ADDON_NAME}.lua`;
/** The game cuts a longer TOC line. */
const MAX_TOC_LINE_LENGTH = 1024;
/** Languages the product speaks besides English. Each needs its own description and category in the TOC. */
const TRANSLATED_LOCALES = ['esES', 'esMX'];
const TRANSLATED_TAGS = ['Notes', 'Category'];
/** The tools of the developer. The packager leaves out the folder (.pkgmeta) and the lines between these marks. */
const DEVELOPER_FOLDER = 'Dev/';
const [UNPACKAGED_START, UNPACKAGED_END] = ['#@do-not-package@', '#@end-do-not-package@'];

const report = createReport('toc');

/** True when the path exists with exactly this letter case, folder by folder. */
function existsWithExactCase(relativePath) {
    let folder = repositoryRoot;
    for (const part of relativePath.split('/')) {
        let names;
        try {
            names = readdirSync(folder);
        } catch {
            return false;
        }
        if (!names.includes(part)) {
            return false;
        }
        folder = join(folder, part);
    }
    return true;
}

/** The files an XML of the game loads, following the ones it includes. */
function filesLoadedByXml(xmlPath) {
    const folder = xmlPath.includes('/') ? xmlPath.slice(0, xmlPath.lastIndexOf('/') + 1) : '';
    const loaded = [];
    for (const [, tag, file] of readText(xmlPath).matchAll(/<(Script|Include)\s+file="([^"]+)"/g)) {
        const path = folder + file.replaceAll('\\', '/');
        if (!existsWithExactCase(path)) {
            report.problem(`${xmlPath}: ${file} does not exist with that exact name.`);
        } else if (tag === 'Include') {
            loaded.push(path, ...filesLoadedByXml(path));
        } else {
            loaded.push(path);
        }
    }
    return loaded;
}

const tags = new Map();
const listedFiles = [];
let isPackaged = true;
readText(TOC_FILE).split(/\r?\n/).forEach((line, index) => {
    const lineNumber = index + 1;
    if (line.length > MAX_TOC_LINE_LENGTH) {
        report.problem(`${TOC_FILE}:${lineNumber}: the line has more than ${MAX_TOC_LINE_LENGTH} characters.`);
    }
    if (line === UNPACKAGED_START || line === UNPACKAGED_END) {
        isPackaged = line === UNPACKAGED_END;
    }
    const tag = line.match(/^##\s*([^:]+?)\s*:\s*(.*)$/);
    if (tag) {
        tags.set(tag[1], tag[2]);
    } else if (line.trim() !== '' && !line.startsWith('#')) {
        const path = line.trim().replaceAll('\\', '/');
        listedFiles.push({ path, lineNumber });
        if (path.startsWith(DEVELOPER_FOLDER) === isPackaged) {
            const place = isPackaged ? 'between' : 'out of';
            report.problem(`${TOC_FILE}:${lineNumber}: ${path} must be ${place} the marks ${UNPACKAGED_START}.`);
        }
    }
});

const seen = new Set();
for (const { path, lineNumber } of listedFiles) {
    if (seen.has(path)) {
        report.problem(`${TOC_FILE}:${lineNumber}: ${path} is listed twice.`);
    }
    seen.add(path);
    if (!existsWithExactCase(path)) {
        report.problem(`${TOC_FILE}:${lineNumber}: ${path} does not exist with that exact name.`);
    } else if (path.endsWith('.xml')) {
        filesLoadedByXml(path);
    }
}

for (const file of listFiles('.', '.lua')) {
    if (!seen.has(file)) {
        report.problem(`${file} is not listed in ${TOC_FILE}, so the game never loads it.`);
    }
}

if (!isPackaged) {
    report.problem(`${TOC_FILE}: ${UNPACKAGED_END} is missing.`);
}
if (!readText('.pkgmeta').split(/\r?\n/).includes('  - Dev')) {
    report.problem('.pkgmeta does not ignore Dev, so the package would have it.');
}

const listedLua = listedFiles.map((file) => file.path).filter((path) => path.endsWith('.lua'));
if (listedLua[0] !== FIRST_LUA_FILE) {
    report.problem(`${TOC_FILE}: ${FIRST_LUA_FILE} must be the first Lua file, and it is ${listedLua[0]}.`);
}
if (listedLua.at(-1) !== LAST_LUA_FILE) {
    report.problem(`${TOC_FILE}: ${LAST_LUA_FILE} must be the last Lua file, and it is ${listedLua.at(-1)}.`);
}

for (const tag of ['Interface', 'Title', 'Version', ...TRANSLATED_TAGS]) {
    if (!tags.get(tag)) {
        report.problem(`${TOC_FILE}: "## ${tag}:" is missing or empty.`);
    }
}
for (const tag of TRANSLATED_TAGS) {
    for (const locale of TRANSLATED_LOCALES) {
        if (!tags.get(`${tag}-${locale}`)) {
            report.problem(`${TOC_FILE}: "## ${tag}-${locale}:" is missing or empty.`);
        }
    }
}
for (const version of (tags.get('Interface') ?? '').split(',')) {
    if (!/^\d{5,6}$/.test(version.trim())) {
        report.problem(`${TOC_FILE}: "${version.trim()}" in "## Interface:" is not a game version such as 120100.`);
    }
}

report.finish(`${listedLua.length} Lua files listed, all present and in order.`);
