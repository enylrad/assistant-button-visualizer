// Runs the tests of tests/*_test.lua in Lua 5.1, the version of the game, compiled to WebAssembly.
//
// The addon is loaded in the order of the TOC.
import assert from 'node:assert/strict';
import { describe, test } from 'node:test';
import { Lua } from 'wasmoon-lua5.1';
import { TOC_FILE, listFiles, readText } from '../tools/checks/lib.mjs';

const TEST_FOLDER = 'tests';
const TEST_SUFFIX = '_test.lua';

const addonFiles = readText(TOC_FILE)
    .split(/\r?\n/)
    .map((line) => line.trim().replaceAll('\\', '/'))
    .filter((path) => path.endsWith('.lua') && !path.startsWith('#'));

/** Opens a test file in a Lua of its own, and hands it to `use`. */
async function withTestFile(path, use) {
    const lua = await Lua.create();
    try {
        lua.ctx.readSource = readText;
        lua.ctx.addonFiles = addonFiles.join('\n');
        lua.ctx.testFile = path;
        await lua.doString(`
            local read, files, path = readSource, addonFiles, testFile
            readSource, addonFiles, testFile = nil, nil, nil
            local runner = assert(loadstring(read("tests/suite.lua"), "@tests/suite.lua"))(read, files)
            testNames, runTest = runner.open(path), runner.run
        `);
        const { testNames, runTest } = lua.ctx;
        return await use(testNames.split('\n').filter(Boolean), runTest);
    } finally {
        lua.global.close();
    }
}

const testFiles = listFiles(TEST_FOLDER, TEST_SUFFIX);
assert.ok(testFiles.length > 0, `there is no test file in ${TEST_FOLDER}.`);

for (const path of testFiles) {
    const names = await withTestFile(path, (testNames) => testNames);
    assert.ok(names.length > 0, `${path} declares no test.`);
    describe(path, () => {
        names.forEach((name, index) => {
            test(name, () =>
                withTestFile(path, (_, runTest) => {
                    const problem = runTest(index + 1);
                    if (problem) {
                        // Only the trace of Lua says where it failed.
                        const failure = new Error(problem);
                        failure.stack = problem;
                        throw failure;
                    }
                }),
            );
        });
    });
}
