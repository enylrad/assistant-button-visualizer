import assert from 'node:assert/strict';
import { test } from 'node:test';
import { draw, SHAPES } from './masks.mjs';

test('a mask is whole in the center and empty in the corners', () => {
    for (const [name, getOpacity] of Object.entries(SHAPES)) {
        const { width, height, pixels } = draw(getOpacity);
        const getPixel = (x, y) => pixels[(y * width + x) * 4 + 3];
        assert.equal(getPixel(width / 2, height / 2), 255, name);
        const corners = [[0, 0], [width - 1, 0], [0, height - 1], [width - 1, height - 1]];
        assert.deepEqual(corners.map(([x, y]) => getPixel(x, y)), [0, 0, 0, 0], name);
    }
});
