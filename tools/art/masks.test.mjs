import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { test } from 'node:test';
import { toBlp } from './blp.mjs';
import { draw, MEDIA_FOLDER, SHAPES } from './masks.mjs';

const LARGEST_IMAGE = 32 * 1024;
const SIDE = 8;
const RED = [255, 0, 0];

test('the masks are the ones that are drawn here, and nothing else is in the folder', () => {
    const names = Object.keys(SHAPES).map((name) => `${name}.blp`);
    assert.deepEqual(readdirSync(MEDIA_FOLDER).sort(), names.sort());
    for (const [name, getOpacity] of Object.entries(SHAPES)) {
        const file = readFileSync(join(MEDIA_FOLDER, `${name}.blp`));
        assert.ok(file.equals(toBlp(draw(getOpacity))), `${name} is old: run npm run art`);
        assert.ok(file.length <= LARGEST_IMAGE, `${name} has ${file.length} bytes`);
    }
});

test('a mask is whole in the center and empty in the corners', () => {
    for (const [name, getOpacity] of Object.entries(SHAPES)) {
        const { width, height, pixels } = draw(getOpacity);
        const getPixel = (x, y) => pixels[(y * width + x) * 4 + 3];
        assert.equal(getPixel(width / 2, height / 2), 255, name);
        const corners = [[0, 0], [width - 1, 0], [0, height - 1], [width - 1, height - 1]];
        assert.deepEqual(corners.map(([x, y]) => getPixel(x, y)), [0, 0, 0, 0], name);
    }
});

test('an image is written with each smaller size, until one pixel', () => {
    const pixels = Float64Array.from({ length: SIDE * SIDE * 4 }, (_, i) => [...RED, 255][i % 4]);
    const file = toBlp({ width: SIDE, height: SIDE, pixels });
    assert.equal(file.toString('latin1', 0, 4), 'BLP2');
    assert.deepEqual([...file.subarray(8, 12)], [2, 8, 7, 1]);
    assert.deepEqual([file.readUInt32LE(12), file.readUInt32LE(16)], [8, 8]);
    assert.deepEqual([0, 1, 2, 3, 4].map((i) => file.readUInt32LE(20 + i * 4)), [1172, 1236, 1252, 1268, 0]);
    assert.deepEqual([0, 1, 2, 3, 4].map((i) => file.readUInt32LE(84 + i * 4)), [64, 16, 16, 16, 0]);
    assert.equal(file.length, 1284);
    const block = file.subarray(1172, 1188); // opaque, and red in the 16 bits of each of its two colors
    assert.deepEqual([block[0], block[1], block.readUInt16LE(8), block.readUInt16LE(10)], [255, 255, 0xf800, 0xf800]);
});
