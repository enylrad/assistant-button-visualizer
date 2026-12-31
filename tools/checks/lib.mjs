// What the checks share: where the repository is, how its Lua is parsed and how a failure is reported.
import { readFileSync, readdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import luaparse from 'luaparse';

export const repositoryRoot = join(dirname(fileURLToPath(import.meta.url)), '..', '..');

export const ADDON_NAME = 'AssistantButtonVisualizer';
export const TOC_FILE = `${ADDON_NAME}.toc`;

/** Folders whose Lua is not the addon's own code. `.claude` can hold whole copies of the repository, in `worktrees`. */
const FOREIGN_FOLDERS = new Set(['.claude', '.git', '.release', 'Libs', 'node_modules', 'tests', 'tools']);

export function readText(relativePath) {
    return readFileSync(join(repositoryRoot, relativePath), 'utf8');
}

/** The version players see, or undefined if the TOC has none. */
export function readTocVersion() {
    return readText(TOC_FILE).match(/^## Version:\s*(\S+)\s*$/m)?.[1];
}

/** Parses a Lua file as the game does: Lua 5.1. */
export function parseLua(relativePath) {
    return luaparse.parse(readText(relativePath), { luaVersion: '5.1', locations: true, comments: false });
}

/** Every file under `folder` with the given extension, as paths relative to the repository, with forward slashes. */
export function listFiles(folder, extension) {
    const found = [];
    for (const entry of readdirSync(join(repositoryRoot, folder), { withFileTypes: true })) {
        const relativePath = folder === '.' ? entry.name : `${folder}/${entry.name}`;
        if (entry.isDirectory()) {
            if (!FOREIGN_FOLDERS.has(entry.name)) {
                found.push(...listFiles(relativePath, extension));
            }
        } else if (entry.name.endsWith(extension)) {
            found.push(relativePath);
        }
    }
    return found.sort();
}

/** Calls `visit` with every node of a syntax tree. */
export function walk(node, visit) {
    if (!node || typeof node !== 'object') {
        return;
    }
    if (Array.isArray(node)) {
        node.forEach((child) => walk(child, visit));
        return;
    }
    if (typeof node.type === 'string') {
        visit(node);
    }
    for (const [key, child] of Object.entries(node)) {
        if (key !== 'loc') {
            walk(child, visit);
        }
    }
}

/** The text of a string literal. luaparse keeps it only as written, with its quotes and escapes. */
export function stringValue(node) {
    if (node.value !== null && node.value !== undefined) {
        return node.value;
    }
    const raw = node.raw;
    if (raw.startsWith('[')) {
        return raw.replace(/^\[=*\[\n?/, '').replace(/\]=*\]$/, '');
    }
    return raw.slice(1, -1).replace(/\\(\d{1,3}|.)/g, (_, escaped) => {
        const simple = { n: '\n', t: '\t', r: '\r', '\\': '\\', '"': '"', "'": "'" };
        return /^\d/.test(escaped) ? String.fromCharCode(Number(escaped)) : simple[escaped] ?? escaped;
    });
}

/** Collects what a check finds and ends the process with it. */
export function createReport(checkName) {
    const problems = [];
    return {
        problem(message) {
            problems.push(message);
        },
        finish(summary) {
            if (problems.length > 0) {
                problems.forEach((message) => console.error(`${checkName}: ${message}`));
                console.error(`${checkName}: ${problems.length} problem(s).`);
                process.exit(1);
            }
            console.log(`${checkName}: ${summary}`);
        },
    };
}
