import assert from 'node:assert/strict';
import { test } from 'node:test';
import { toBlp } from './blp.mjs';

const SIDE = 8;
const RED = 0xf800; // in the 16 bits that a color takes

/** A red square with that opacity, written for the game. */
function write(opacity) {
    const pixels = Float64Array.from({ length: SIDE * SIDE * 4 }, (_, i) => [255, 0, 0, opacity][i % 4]);
    return toBlp({ width: SIDE, height: SIDE, pixels });
}

/** The first four numbers of a list of the header. */
const readList = (file, at) => [0, 1, 2, 3, 4].map((i) => file.readUInt32LE(at + i * 4));

test('an image is written with each smaller size, until one pixel', () => {
    const file = write(128);
    assert.equal(file.toString('latin1', 0, 4), 'BLP2');
    assert.deepEqual([...file.subarray(8, 12)], [2, 8, 7, 1]);
    assert.deepEqual([file.readUInt32LE(12), file.readUInt32LE(16)], [SIDE, SIDE]);
    assert.deepEqual(readList(file, 20), [1172, 1236, 1252, 1268, 0]);
    assert.deepEqual(readList(file, 84), [64, 16, 16, 16, 0]);
    assert.equal(file.length, 1284);
    const block = file.subarray(1172, 1188);
    assert.deepEqual([block[0], block[1], block.readUInt16LE(8), block.readUInt16LE(10)], [128, 128, RED, RED]);
});

test('an image without transparency takes half', () => {
    const file = write(255);
    assert.deepEqual([...file.subarray(8, 12)], [2, 0, 0, 1]);
    assert.deepEqual(readList(file, 20), [1172, 1204, 1212, 1220, 0]);
    assert.deepEqual(readList(file, 84), [32, 8, 8, 8, 0]);
    assert.equal(file.length, 1228);
    assert.deepEqual([file.readUInt16LE(1172), file.readUInt16LE(1174)], [RED, RED]);
});
