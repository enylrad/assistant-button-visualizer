import assert from 'node:assert/strict';
import { test } from 'node:test';
import { isVersion, notesOf, readEntries } from './changelog.mjs';

const CHANGELOG = `# Changelog

An introduction.

## [0.2.0] - 2026-02-01

### Added
- A pet.

## [0.2.0] - 2026-02-01 (Español)

### Añadido
- Una mascota.

## [0.1.0] - 2026-01-01

- First version.

[0.1.0]: https://example.com/v0.1.0
`;

const NOTES = `## [0.2.0] - 2026-02-01

### Added
- A pet.

## [0.2.0] - 2026-02-01 (Español)

### Añadido
- Una mascota.
`;

test('the notes of a version hold both languages and nothing of another version', () => {
    assert.equal(notesOf(CHANGELOG, '0.2.0'), NOTES);
});

test('English comes first, whatever the order of the file', () => {
    const spanishFirst = '## [1.0.0] - 2026-03-01 (Español)\n\n- Hola.\n\n## [1.0.0] - 2026-03-01\n\n- Hello.\n';
    assert.equal(
        notesOf(spanishFirst, '1.0.0'),
        '## [1.0.0] - 2026-03-01\n\n- Hello.\n\n## [1.0.0] - 2026-03-01 (Español)\n\n- Hola.\n',
    );
});

test('a file with Windows line endings gives the same notes', () => {
    assert.equal(notesOf(CHANGELOG.replaceAll('\n', '\r\n'), '0.2.0'), NOTES);
});

test('a version without one of its languages, or that does not exist, is refused', () => {
    assert.throws(() => notesOf(CHANGELOG, '0.1.0'), /0\.1\.0 has no entry in Spanish/);
    assert.throws(() => notesOf(CHANGELOG, '0.2'), /0\.2 has no entry in English/);
});

test('the addresses at the end of the file belong to no entry', () => {
    assert.equal(readEntries(CHANGELOG).at(-1).text, '## [0.1.0] - 2026-01-01\n\n- First version.');
});

test('a version is three numbers, or a beta of them that the packager knows as one', () => {
    for (const version of ['0.5.1', '1.0.0-beta.1', '1.0.0-beta.12']) {
        assert.equal(isVersion(version), true, version);
    }
    for (const version of ['1.0', '1.0.0-beta', '1.0.0-rc.1', '1.0.0beta1', 'v1.0.0', '1.0.0-beta.1 ']) {
        assert.equal(isVersion(version), false, version);
    }
});

test('the notes of a beta are not the ones of its version', () => {
    const both = ['1.0.0', '1.0.0-beta.1'].flatMap((version) => [
        `## [${version}] - 2026-03-01\n\n- In ${version}.`,
        `## [${version}] - 2026-03-01 (Español)\n\n- En ${version}.`,
    ]);
    assert.equal(notesOf(both.join('\n\n'), '1.0.0-beta.1'), `${both[2]}\n\n${both[3]}\n`);
});
