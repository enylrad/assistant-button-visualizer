import { CHANNELS } from './blp.mjs';

const HEADER = 18;
const TOP_FIRST = 0x20; // whether the first row is the one at the top

/** Reads a TGA of 32 bits without compression, as { width, height, pixels }. */
export function readTga(file) {
    const [width, height] = [file.readUInt16LE(12), file.readUInt16LE(14)];
    if (file[2] !== 2 || file[16] !== CHANNELS * 8) {
        throw new Error('only a TGA of 32 bits without compression');
    }
    const pixels = new Float64Array(width * height * CHANNELS);
    for (let y = 0; y < height; y++) {
        const row = file[17] & TOP_FIRST ? y : height - 1 - y;
        for (let x = 0; x < width; x++) {
            const from = HEADER + file[0] + (row * width + x) * CHANNELS;
            const [blue, green, red, opacity] = file.subarray(from, from + CHANNELS);
            pixels.set([red, green, blue, opacity], (y * width + x) * CHANNELS);
        }
    }
    return { width, height, pixels };
}
