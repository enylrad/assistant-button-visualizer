import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { test } from 'node:test';
import { toBlp } from './blp.mjs';
import { IMAGES, MEDIA_FOLDER } from './images.mjs';

const LARGEST_IMAGE = 48 * 1024;
const TOC = new URL('../../AssistantButtonVisualizer.toc', import.meta.url);
const ICON_LINE = /^## IconTexture: Interface\\AddOns\\AssistantButtonVisualizer\\Media\\(\w+)\r?$/m;

test('the images are the ones that are made here, and nothing else is in the folder', () => {
    const names = Object.keys(IMAGES).map((name) => `${name}.blp`);
    assert.deepEqual(readdirSync(MEDIA_FOLDER).sort(), names.sort());
    for (const [name, image] of Object.entries(IMAGES)) {
        const file = readFileSync(join(MEDIA_FOLDER, `${name}.blp`));
        assert.ok(file.equals(toBlp(image)), `${name} is old: run npm run art`);
        assert.ok(file.length <= LARGEST_IMAGE, `${name} has ${file.length} bytes`);
    }
});

test('the icon that the TOC names is one of them', () => {
    const [, name] = readFileSync(TOC, 'utf8').match(ICON_LINE);
    assert.ok(name in IMAGES, `there is no ${name}`);
});
