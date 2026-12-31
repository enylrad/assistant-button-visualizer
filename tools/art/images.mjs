// Writes the images of the addon to Media/, in the format of the game. Run with npm run art after changing one.
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { toBlp } from './blp.mjs';
import { draw, SHAPES } from './masks.mjs';
import { readTga } from './tga.mjs';

export const MEDIA_FOLDER = fileURLToPath(new URL('../../Media/', import.meta.url));

/** Reads a picture that is beside this file. */
const read = (name) => readTga(readFileSync(new URL(`${name}.tga`, import.meta.url)));

/** The pictures of the window of the options. */
const GLYPHS = [
    'Look',
    'Signals',
    'Eye',
    'Swords',
    'Reticle',
    'Portal',
    'Horseshoe',
    'People',
    'Person',
    'Specialist',
];

/** Each image of Media/, as { width, height, pixels }, by its name. */
export const IMAGES = {
    Icon: read('Icon'),
    Landscape: read('Landscape'),
    ...Object.fromEntries(GLYPHS.map((name) => [name, read(name)])),
    ...Object.fromEntries(Object.entries(SHAPES).map(([name, getOpacity]) => [name, draw(getOpacity)])),
};

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
    for (const [name, image] of Object.entries(IMAGES)) {
        writeFileSync(join(MEDIA_FOLDER, `${name}.blp`), toBlp(image));
    }
}
