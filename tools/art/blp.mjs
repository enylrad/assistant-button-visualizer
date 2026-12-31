// Writes an image in the format of the game: compressed (BLP2, with DXT5 or, without transparency, with DXT1), and with
// its smaller sizes inside, so that it is clean at any size.

export const CHANNELS = 4; // red, green, blue and opacity, from 0 to 255
const BLOCK = 4; // pixels on each side of what is compressed together
const BLP_HEADER = 1172; // with the palette that this kind does not use
const OFFSETS_AT = 20; // where the header says where each size begins, and after that how long each one is
const MOST_SIZES = 16;
const COLOR_BYTES = 8; // of each block
const OPACITY_BYTES = 8; // before them, if the image has transparency
const OPAQUE = 255;
// How it is compressed, the bits of its opacity, the kind of compression, and whether it has the smaller sizes.
const DXT5 = [2, 8, 7, 1];
const DXT1 = [2, 0, 0, 1];
const SPREAD_STEPS = 4; // pixels that the color goes on out of the drawing, so that its edge is not dark

/** The image at half its size. A pixel counts for its color as much as it is seen. */
function halve({ width, height, pixels }) {
    const half = { width: Math.max(1, width >> 1), height: Math.max(1, height >> 1) };
    half.pixels = new Float64Array(half.width * half.height * CHANNELS);
    const [stepX, stepY] = [width / half.width, height / half.height];
    for (let y = 0; y < half.height; y++) {
        for (let x = 0; x < half.width; x++) {
            const sum = [0, 0, 0, 0];
            for (let j = 0; j < stepY; j++) {
                for (let i = 0; i < stepX; i++) {
                    const from = ((y * stepY + j) * width + x * stepX + i) * CHANNELS;
                    const opacity = pixels[from + 3];
                    [0, 1, 2].forEach((channel) => (sum[channel] += pixels[from + channel] * opacity));
                    sum[3] += opacity;
                }
            }
            const color = sum.slice(0, 3).map((value) => (sum[3] ? value / sum[3] : 0));
            half.pixels.set([...color, sum[3] / (stepX * stepY)], (y * half.width + x) * CHANNELS);
        }
    }
    return half;
}

/** Gives the pixels that are not seen the color of the ones beside them. */
function spreadColor({ width, height, pixels }) {
    const spread = Float64Array.from(pixels);
    const hasColor = Array.from({ length: width * height }, (_, i) => pixels[i * CHANNELS + 3] > 0);
    for (let step = 0; step < SPREAD_STEPS; step++) {
        const before = [...hasColor];
        for (let i = 0; i < before.length; i++) {
            const [x, y] = [i % width, Math.floor(i / width)];
            const beside = [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, 1], [-1, 1], [1, -1]]
                .map(([dx, dy]) => [x + dx, y + dy])
                .filter(([a, b]) => a >= 0 && b >= 0 && a < width && b < height && before[b * width + a])
                .map(([a, b]) => (b * width + a) * CHANNELS);
            if (!before[i] && beside.length > 0) {
                [0, 1, 2].forEach((channel) => {
                    spread[i * CHANNELS + channel] =
                        beside.reduce((sum, from) => sum + spread[from + channel], 0) / beside.length;
                });
                hasColor[i] = true;
            }
        }
    }
    return { width, height, pixels: spread };
}

const clamp = (value, limit) => Math.min(limit, Math.max(0, Math.round(value)));
const pack = ([red, green, blue]) =>
    (clamp((red * 31) / 255, 31) << 11) | (clamp((green * 63) / 255, 63) << 5) | clamp((blue * 31) / 255, 31);
const unpack = (color) => [((color >> 11) * 255) / 31, (((color >> 5) & 63) * 255) / 63, ((color & 31) * 255) / 31];
const getError = (a, b) => (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2 + (a[2] - b[2]) ** 2;
const nearest = (values, getCost) =>
    values.reduce((best, value, i) => (getCost(value) < getCost(values[best]) ? i : best), 0);

/** Two colors and, for each pixel, which mix of them it is. Every pair of colors of the block is tried as both ends. */
function writeColors(block, out, at) {
    const colors = block.map((pixel) => pixel.slice(0, 3));
    let best = { cost: Infinity };
    for (const first of new Set(colors.map(pack))) {
        for (const second of new Set(colors.map(pack))) {
            if (first < second) {
                continue;
            }
            const [a, b] = [unpack(first), unpack(second)];
            const mixes = [a, b, a.map((v, i) => (2 * v + b[i]) / 3), a.map((v, i) => (v + 2 * b[i]) / 3)];
            const indices = colors.map((color) => nearest(mixes, (mix) => getError(mix, color)));
            const costs = colors.map((color, i) => getError(mixes[indices[i]], color) * (block[i][3] + 1));
            const cost = costs.reduce((sum, value) => sum + value, 0);
            if (cost < best.cost) {
                best = { cost, first, second, indices };
            }
        }
    }
    out.writeUInt16LE(best.first, at);
    out.writeUInt16LE(best.second, at + 2);
    out.writeUInt32LE(best.indices.reduce((bits, index, i) => bits + index * 4 ** i, 0), at + 4);
}

/** The most and the least opaque, and which of the eight steps between both each pixel is. */
function writeOpacity(block, out, at) {
    const values = block.map((pixel) => clamp(pixel[3], 255));
    const [most, least] = [Math.max(...values), Math.min(...values)];
    out[at] = most;
    out[at + 1] = least;
    const steps = [most, least, ...[6, 5, 4, 3, 2, 1].map((part) => (part * most + (7 - part) * least) / 7)];
    let bits = 0n;
    values.forEach((value, i) => {
        const index = most === least ? 0 : nearest(steps, (step) => Math.abs(step - value));
        bits |= BigInt(index) << BigInt(3 * i);
    });
    out.writeUIntLE(Number(bits), at + 2, 6);
}

function compress({ width, height, pixels }, isOpaque) {
    const [columns, rows] = [Math.ceil(width / BLOCK), Math.ceil(height / BLOCK)];
    const blockBytes = isOpaque ? COLOR_BYTES : OPACITY_BYTES + COLOR_BYTES;
    const out = Buffer.alloc(columns * rows * blockBytes);
    for (let i = 0; i < columns * rows; i++) {
        const [left, top] = [(i % columns) * BLOCK, Math.floor(i / columns) * BLOCK];
        const block = Array.from({ length: BLOCK * BLOCK }, (_, j) => {
            const x = Math.min(width - 1, left + (j % BLOCK));
            const y = Math.min(height - 1, top + Math.floor(j / BLOCK));
            const from = (y * width + x) * CHANNELS;
            return [...pixels.subarray(from, from + CHANNELS)];
        });
        if (!isOpaque) {
            writeOpacity(block, out, i * blockBytes);
        }
        writeColors(block, out, (i + 1) * blockBytes - COLOR_BYTES);
    }
    return out;
}

/** An image, as { width, height, pixels }, as the bytes of a BLP2. */
export function toBlp(image) {
    const isOpaque = image.pixels.every((value, i) => i % CHANNELS !== CHANNELS - 1 || value === OPAQUE);
    const sizes = [image];
    while (sizes.at(-1).width > 1 || sizes.at(-1).height > 1) {
        sizes.push(halve(sizes.at(-1)));
    }
    const parts = sizes.map((size) => compress(spreadColor(size), isOpaque));
    const header = Buffer.alloc(BLP_HEADER);
    header.write('BLP2', 'latin1');
    header.writeUInt32LE(1, 4);
    header.set(isOpaque ? DXT1 : DXT5, 8);
    header.writeUInt32LE(image.width, 12);
    header.writeUInt32LE(image.height, 16);
    let offset = BLP_HEADER;
    parts.forEach((part, i) => {
        header.writeUInt32LE(offset, OFFSETS_AT + i * 4);
        header.writeUInt32LE(part.length, OFFSETS_AT + (MOST_SIZES + i) * 4);
        offset += part.length;
    });
    return Buffer.concat([header, ...parts]);
}
