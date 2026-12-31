// Draws the masks that give the icon its shape, and writes them to Media/. Run with npm run art after changing one.
// The game reads a mask from its opacity: what is opaque is seen. The square needs none.
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { CHANNELS, toBlp } from './blp.mjs';

export const MEDIA_FOLDER = fileURLToPath(new URL('../../Media/', import.meta.url));

const SIDE = 128; // pixels, the largest that the player can choose for the icon
const RADIUS = SIDE / 2 - 1; // a pixel stays free, so that the edge is not cut
const HALF_PIXEL = 0.5; // the edge goes from opaque to nothing in one pixel, half on each side
const CORNER = SIDE * 0.22; // radius of the corners of the rounded square
const SOLID = RADIUS * 0.6; // where the soft circle begins to fade out
const WHITE = 255;

const clamp = (value) => Math.min(1, Math.max(0, value));

/** How opaque each shape is, from 0 to 1, at a point counted in pixels from its center. */
export const SHAPES = {
    Circle: (x, y) => RADIUS - Math.hypot(x, y) + HALF_PIXEL,
    SoftCircle: (x, y) => {
        const faded = clamp((Math.hypot(x, y) - SOLID) / (RADIUS - SOLID));
        return 1 - faded * faded * (3 - 2 * faded);
    },
    Rounded: (x, y) => {
        const [outX, outY] = [x, y].map((side) => Math.abs(side) - (RADIUS - CORNER));
        const outside = Math.hypot(Math.max(outX, 0), Math.max(outY, 0));
        const inside = Math.min(Math.max(outX, outY), 0);
        return HALF_PIXEL - (outside + inside - CORNER);
    },
};

/** Draws a shape in white. */
export function draw(getOpacity) {
    const pixels = new Float64Array(SIDE * SIDE * CHANNELS).fill(WHITE);
    for (let y = 0; y < SIDE; y++) {
        for (let x = 0; x < SIDE; x++) {
            const [fromCenterX, fromCenterY] = [x, y].map((side) => side + HALF_PIXEL - SIDE / 2);
            const opacity = Math.round(clamp(getOpacity(fromCenterX, fromCenterY)) * WHITE);
            pixels[(y * SIDE + x) * CHANNELS + CHANNELS - 1] = opacity;
        }
    }
    return { width: SIDE, height: SIDE, pixels };
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
    for (const [name, getOpacity] of Object.entries(SHAPES)) {
        writeFileSync(join(MEDIA_FOLDER, `${name}.blp`), toBlp(draw(getOpacity)));
    }
}
