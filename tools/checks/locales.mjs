// Refuses a text that is missing in a language, one that fills in something else, and one nobody shows.
//
// The game never complains about any of these: a missing key falls back to English and then to its own name
// (Core/Locale.lua), so a slip here reaches players unnoticed.
import { createReport, listFiles, parseLua, stringValue, walk } from './lib.mjs';

const BASE_LOCALE = 'enUS';
const report = createReport('locales');

/** `ns.<tableName>.<code> = { ... }` in a file, as { code, table }. */
function findLocaleTable(syntaxTree, tableName) {
    let found;
    walk(syntaxTree, (node) => {
        if (node.type !== 'AssignmentStatement' || node.init[0]?.type !== 'TableConstructorExpression') {
            return;
        }
        const target = node.variables[0];
        const holder = target.type === 'MemberExpression' ? target.base : undefined;
        if (holder?.type === 'MemberExpression' && holder.identifier.name === tableName) {
            found = { code: target.identifier.name, table: node.init[0] };
        }
    });
    return found;
}

/** The conversions a text takes, such as ["%d", "%s"]. `%%` is a plain percent sign and is left out. */
function formatTokens(text) {
    const tokens = text.replaceAll('%%', '').match(/%(\d+\$)?[-+ #0]*\d*(\.\d+)?[a-zA-Z]/g) ?? [];
    const isPositional = tokens.some((token) => /^%\d+\$/.test(token));
    // Positional tokens may come in any order; the others fill in as they are written.
    return (isPositional ? [...tokens].sort() : tokens).join(' ');
}

/**
 * Flattens a table of texts to a map from the path of each text to the text. A list of phrases gives one entry per
 * phrase, so that two languages can be compared phrase by phrase.
 */
function flattenTexts(table, file, path = []) {
    const texts = new Map();
    let listIndex = 0;
    for (const field of table.fields) {
        let key;
        if (field.type === 'TableKeyString') {
            key = field.key.name;
        } else if (field.type === 'TableKey' && field.key.type === 'StringLiteral') {
            key = stringValue(field.key);
        } else {
            listIndex += 1;
            key = `#${listIndex}`;
        }
        const fieldPath = [...path, key];
        const name = fieldPath.join('.');
        if (field.value.type === 'TableConstructorExpression') {
            for (const [childName, text] of flattenTexts(field.value, file, fieldPath)) {
                texts.set(childName, text);
            }
        } else if (field.value.type === 'StringLiteral') {
            if (texts.has(name)) {
                report.problem(`${file}:${field.loc.start.line}: ${name} is defined twice.`);
            }
            texts.set(name, stringValue(field.value));
        } else {
            report.problem(`${file}:${field.loc.start.line}: ${name} is not a text or a table of texts.`);
        }
    }
    return texts;
}

/** Reads every language of one kind of table, and returns a map from the locale code to { file, texts }. */
function readLocales(files, tableName) {
    const locales = new Map();
    for (const file of files) {
        const found = findLocaleTable(parseLua(file), tableName);
        if (!found) {
            report.problem(`${file}: no ns.${tableName}.<locale> table was found.`);
            continue;
        }
        locales.set(found.code, { file, texts: flattenTexts(found.table, file) });
    }
    return locales;
}

/** Every language has the same texts as the base one, each taking the same values. */
function compareWithBase(locales) {
    const base = locales.get(BASE_LOCALE);
    if (!base) {
        report.problem(`the base locale ${BASE_LOCALE} is missing.`);
        return;
    }
    for (const [code, locale] of locales) {
        if (code === BASE_LOCALE) {
            continue;
        }
        for (const [name, baseText] of base.texts) {
            const text = locale.texts.get(name);
            if (text === undefined) {
                report.problem(`${locale.file}: ${name} is missing (it is in ${base.file}).`);
            } else if (formatTokens(text) !== formatTokens(baseText)) {
                report.problem(
                    `${locale.file}: ${name} takes "${formatTokens(text)}" but ${BASE_LOCALE} takes "${formatTokens(baseText)}".`,
                );
            }
        }
        for (const name of locale.texts.keys()) {
            if (!base.texts.has(name)) {
                report.problem(`${locale.file}: ${name} is not in ${base.file}.`);
            }
        }
    }
}

/** True for `L` and `ns.L`, the lookup table of Core/Locale.lua. */
function isLookupTable(node) {
    return (
        (node.type === 'Identifier' && node.name === 'L') ||
        (node.type === 'MemberExpression' && node.identifier.name === 'L')
    );
}

/**
 * What the code asks for: the keys written directly on the lookup table (`L["KEY"]`, `L.KEY`), which must exist, and
 * every other string of the code, since a key often travels as a value before it is looked up (`L[titleKey]`).
 */
function readCodeUsage(codeFiles) {
    const directKeys = [];
    const strings = new Set();
    for (const file of codeFiles) {
        walk(parseLua(file), (node) => {
            if (node.type === 'StringLiteral') {
                strings.add(stringValue(node));
            } else if (node.type === 'IndexExpression' && isLookupTable(node.base)) {
                if (node.index.type === 'StringLiteral') {
                    directKeys.push({ key: stringValue(node.index), file, line: node.loc.start.line });
                }
            } else if (node.type === 'MemberExpression' && isLookupTable(node.base)) {
                directKeys.push({ key: node.identifier.name, file, line: node.loc.start.line });
                strings.add(node.identifier.name);
            }
        });
    }
    return { directKeys, strings };
}

/** A key is shown if the code names it, or builds it from a piece that the code names (`"SOURCE_" .. id`). */
function isKeyUsed(key, strings) {
    if (strings.has(key)) {
        return true;
    }
    for (const piece of strings) {
        const isFamilyPrefix = piece.endsWith('_') && key.startsWith(piece);
        const isFamilySuffix = piece.startsWith('_') && key.endsWith(piece);
        if (piece.length > 1 && (isFamilyPrefix || isFamilySuffix)) {
            return true;
        }
    }
    return false;
}

const luaFiles = listFiles('.', '.lua');
const textFiles = luaFiles.filter((file) => /^Locales\/[a-z]{2}[A-Z]{2}\.lua$/.test(file));
const codeFiles = luaFiles.filter((file) => !file.startsWith('Locales/'));

const texts = readLocales(textFiles, 'Locales');
compareWithBase(texts);

const baseTexts = texts.get(BASE_LOCALE)?.texts ?? new Map();
const usage = readCodeUsage(codeFiles);
for (const { key, file, line } of usage.directKeys) {
    if (!baseTexts.has(key)) {
        report.problem(`${file}:${line}: the text ${key} is not defined in Locales/${BASE_LOCALE}.lua.`);
    }
}
for (const key of baseTexts.keys()) {
    if (!isKeyUsed(key, usage.strings)) {
        report.problem(`Locales/${BASE_LOCALE}.lua: ${key} is never shown. Remove it from every language, or use it.`);
    }
}

report.finish(`${baseTexts.size} texts agree in ${[...texts.keys()].join(', ')}.`);
