// Writes the images of the addon to Media/, in the format of the game. Run with npm run art after changing one.
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { toBlp } from './blp.mjs';
import { draw, SHAPES } from './masks.mjs';
import { readTga } from './tga.mjs';

export const MEDIA_FOLDER = fileURLToPath(new URL('../../Media/', import.meta.url));

const ICON = readTga(readFileSync(new URL('Icon.tga', import.meta.url)));

/** Each image of Media/, as { width, height, pixels }, by its name. */
export const IMAGES = {
    Icon: ICON,
    ...Object.fromEntries(Object.entries(SHAPES).map(([name, getOpacity]) => [name, draw(getOpacity)])),
};

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
    for (const [name, image] of Object.entries(IMAGES)) {
        writeFileSync(join(MEDIA_FOLDER, `${name}.blp`), toBlp(image));
    }
}
