import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-orangehrm.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. An app
 * of this plugin has the builder's .ddev/config.orangehrm.yaml; `installed` says whether it was built with --install.
 */
function project(kind: 'orangehrm' | 'php' | 'drupal', installed = true) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'orangehrm-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'php'}\n`);
  if (kind === 'orangehrm') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.orangehrm.yaml'), `web_environment:\n  - ORANGEHRM_VERSION=5.9.1\n  - ORANGEHRM_TEST_DATA=${installed}\n`);
    // The test data tool the builder fetched from the step pack.
    fs.writeFileSync(path.join(dir, 'webship-test-setup.php'), '<?php\n');
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.21' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'orangehrm');
  fs.mkdirSync(plugin, { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing/site.feature'), path.join(plugin, 'site.feature'));
  return { root, dir, scripts };
}

/**
 * Run bash with the plugin's functions sourced and `ddev` replaced by a recorder of its command lines; a run of the
 * accounts script also records the password file it is given, as the web container would read it.
 */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() {',
    '  echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  case "$*" in',
    '    *WEBSHIP_TEST_PASSWORD_FILE=*webship-test-setup.php*) stat -c %a .webship-test-password >> "${DDEV_STDIN:-/dev/null}" && cat .webship-test-password >> "${DDEV_STDIN:-/dev/null}" ;;',
    '    *) if [ ! -t 0 ] ; then cat > /dev/null ; fi ;;',
    '  esac',
    '  return 0 ;',
    '}',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the default accounts: an administrator, a supervisor and an employee, each the account of a made-up employee', () => {
  const r = bash('set_orangehrm_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; m="user_${u}_mail" ; p="user_${u}_password" ; g="user_${u}_role" ; e="user_${u}_employee" ; echo "${!n}|${!m}|${!p}|${!g}|${!e}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  const rows = r.stdout.trim().split('\n').map((l) => l.split('|'));
  assert.deepStrictEqual(rows.map((x) => x[0]), ['administrator', 'supervisor', 'employee']);
  assert.deepStrictEqual(rows.map((x) => x[3]), ['Admin', 'ESS', 'ESS']);
  assert.deepStrictEqual(rows.map((x) => x[4]), ['Ada Lovegood', 'Sam Supervisor', 'Emma Employee']);
  for (const [name, mail, password] of rows) {
    assert.strictEqual(mail, `${name}@example.com`);
    assert.ok(password.length >= 10 && /\d/.test(password) && /[A-Za-z]/.test(password) && /[^A-Za-z0-9]/.test(password), 'a password the default password rules accept');
  }
});

test('the accounts are made by the test data tool in the web container, the password in a file only its owner reads, never on a command line', () => {
  const p = project('orangehrm');
  const log = path.join(p.root, 'ddev.log');
  const stdin = path.join(p.root, 'stdin.log');
  const r = bash('set_orangehrm_users ; add_orangehrm_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log, DDEV_STDIN: stdin });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const recorded = fs.readFileSync(log, 'utf8');
  assert.match(recorded, /ddev exec WEBSHIP_TEST_PASSWORD_FILE=\.webship-test-password php webship-test-setup\.php users/);
  assert.doesNotMatch(recorded, /dD\.123123ddd/, 'no password on a command line');
  assert.doesNotMatch(r.stdout, /dD\.123123ddd/, 'no password in the output');
  assert.deepStrictEqual(fs.readFileSync(stdin, 'utf8').split('\n').filter(Boolean), ['600', 'dD.123123ddd'], 'the file is the owner\'s only, and holds the password');
  assert.ok(!fs.existsSync(path.join(p.dir, '.webship-test-password')), 'the file is deleted after');
});

test('cancelling the default accounts runs the tool with cancel', () => {
  const p = project('orangehrm');
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_orangehrm_users ; cancel_orangehrm_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.match(fs.readFileSync(log, 'utf8'), /WEBSHIP_TEST_PASSWORD_FILE=\.webship-test-password php webship-test-setup\.php cancel/, 'the tool signs in as the administrator');
});

test('a site built without --install has no test data: the tools say so and change nothing', () => {
  const p = project('orangehrm', false);
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_orangehrm_users ; add_orangehrm_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stdout, /built without --install/);
  assert.ok(!fs.existsSync(log) || !/webship-test-setup/.test(fs.readFileSync(log, 'utf8')));
});

test('the builder refuses a release that is not one, a bad name, and --add-users without --install, before it changes anything', () => {
  const p = project('orangehrm');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', DDEV_LOG: path.join(p.root, 'ddev.log') };
  const fn = 'trim_project_name() { : ; } ; drop_database() { echo dropped ; } ; ddev_nodejs_version() { echo 24 ; } ; ddev_up() { : ; } ;';
  const tag = bash(`${fn} orangehrm_build`, { ...env, PROJECT_NAME: 'site2', ORANGEHRM_VERSION: 'latest' });
  assert.notStrictEqual(tag.status, 0);
  assert.match(tag.stdout, /takes a release such as 5\.9\.1/);
  const users = bash(`${fn} orangehrm_build`, { ...env, PROJECT_NAME: 'site2', ADD_USERS: 'yes', INSTALL: '' });
  assert.notStrictEqual(users.status, 0);
  assert.match(users.stdout, /--add-users needs --install/);
  const name = bash(`${fn} orangehrm_build`, { ...env, PROJECT_NAME: 'My_Site' });
  assert.notStrictEqual(name.status, 0);
  assert.match(name.stdout, /must be small letters, digits and dashes/);
  for (const r of [tag, users, name]) assert.doesNotMatch(r.stdout, /dropped/, 'nothing was dropped');
});

test('the console tool refuses what is not a console command', () => {
  const p = project('orangehrm');
  const log = path.join(p.root, 'ddev.log');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log };
  const bad = bash('trim_project_name() { : ; } ; orangehrm_console_tool', { ...env, RUN: '; rm -rf /' });
  assert.notStrictEqual(bad.status, 0);
  assert.match(bad.stdout, /--run takes a console command/);
  const good = bash('trim_project_name() { : ; } ; orangehrm_console_tool', { ...env, RUN: 'list --raw' });
  assert.strictEqual(good.status, 0, good.stderr + good.stdout);
  assert.match(fs.readFileSync(log, 'utf8'), /ddev exec php bin\/console list --raw/);
});

test('the testing hook adds the pack, the tags, the browser messages and the users registry, once', () => {
  const p = project('orangehrm');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const first = bash(`testing_configure_orangehrm "${p.dir}"`, env);
  assert.strictEqual(first.status, 0, first.stderr + first.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/orangehrm-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/orangehrm-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/);
  assert.match(cucumber, /ignore: 'status of \(400\|401\|403\|404\|422\)'/, 'the browser messages of the site\'s error statuses');
  assert.match(cucumber, /administrator: \{ password: 'dD\.123123ddd', name: 'Ada Lovegood' \},/);
  assert.match(cucumber, /employee: \{ password: 'dD\.123123ddd', name: 'Emma Employee' \},/);
  assert.match(cucumber, /WEBSHIP_USER_<HANDLE>_USERNAME/, 'how to replace an account');
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/, 'the address of the site');
  const feature = fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8');
  assert.match(feature, /Given I log in as "employee"/, 'a first feature');
  assert.match(first.stdout, /the default accounts are in the site \(administrator supervisor employee\)/);
  // A second run adds nothing and resets nothing.
  const again = bash(`testing_configure_orangehrm "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`testing_configure_orangehrm "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.strictEqual(r.stdout, '');
});
