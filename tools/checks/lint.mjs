// Runs luacheck over the addon with the configuration in .luacheckrc.
//
// On Windows it is the program tools/setup.ps1 installs in tools/bin; elsewhere, the luacheck found in the PATH.
// A missing linter is an error, never a skipped check.
import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import { repositoryRoot } from './lib.mjs';

const installedLuacheck = join(repositoryRoot, 'tools', 'bin', 'luacheck.exe');
const luacheck = existsSync(installedLuacheck) ? installedLuacheck : 'luacheck';

const run = spawnSync(luacheck, ['.', '--no-color', '--quiet'], { cwd: repositoryRoot, stdio: 'inherit' });
if (run.error) {
    console.error('lint: luacheck is not installed. On Windows run ./tools/setup.ps1; elsewhere install luacheck 1.2.0.');
    process.exit(1);
}
process.exit(run.status ?? 1);
