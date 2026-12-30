import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, statSync, utimesSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, dirname, join } from 'node:path';
import { test } from 'node:test';

const SERVER = join(import.meta.dirname, '../..');
const PROGRAM_SOURCES = [
  'Package.swift', 'Sources/Lexicon/Lexicon.swift', 'Resources/dictionaries.sqlite', 'server/Dockerfile', 'server/Package.swift',
  'server/Package.resolved', 'server/Sources/SlowkaServer/main.swift', 'server/japanese/hiragana_words.py', 'server/alwaysdata/start',
];
const ACCOUNT = 'ala';
const WEBSITE = 'https://ala.alwaysdata.net';
const OPERATOR = "Żaneta O'Nowak-$HOME `id`";
const CONTACT = 'kontakt@example.com';
const KEY = /^Authorization: Bearer ([0-9a-f]{64})\n$/;

class TestMac {
  constructor(context) {
    this.home = mkdtempSync(join(tmpdir(), 'slowka-alwaysdata-tests-'));
    context.after(() => rmSync(this.home, { recursive: true }));
    this.project = join(this.home, 'project');
    this.scripts = join(this.project, 'server/alwaysdata');
    this.folder = join(this.home, 'Library/Application Support/Slowka Server');
    this.programs = join(this.home, 'programs');
    this.server = join(this.home, 'server');
    this.login = join(this.home, 'login');
    this.asked = join(this.home, 'asked');
    this.scheduled = join(this.home, 'scheduled');
    this.agent = join(this.home, 'Library/LaunchAgents/pl.filip.slowka.server-backup.plist');
    for (const folder of [this.programs, this.server]) mkdirSync(folder, { recursive: true });
    for (const folder of ['alwaysdata', 'backup']) {
      const isScript = (file) => !file.endsWith('program.tar');
      cpSync(join(SERVER, folder), join(this.project, 'server', folder), { recursive: true, filter: isScript });
    }
    for (const path of PROGRAM_SOURCES) this.addSource(path);
    this.addProgram('ssh', `echo "$1" > "${this.login}"\numask 022\ncd "${this.server}"\nexec sh -c "$2"`);
    this.addProgram('tmutil', '');
    this.addProgram('launchctl', `echo "$1" >> "${this.scheduled}"`);
    this.addProgram('curl', `printf '%s\\n' "$@" > "${this.asked}"\necho answer`);
    this.pack('first');
  }

  addProgram(name, script) {
    writeFileSync(join(this.programs, name), `#!/bin/bash\n${script}\n`, { mode: 0o755 });
  }

  addSource(path) {
    mkdirSync(dirname(join(this.project, path)), { recursive: true });
    writeFileSync(join(this.project, path), '');
  }

  changeSourceAfterPacking(path) {
    const later = new Date(Date.now() + 60_000);
    utimesSync(join(this.project, path), later, later);
  }

  pack(version) {
    const files = join(this.home, version);
    mkdirSync(join(files, 'program'), { recursive: true });
    writeFileSync(join(files, 'program/version'), version);
    writeFileSync(join(files, `program/only-${version}`), '');
    writeFileSync(join(files, 'program/start'), '');
    execFileSync('tar', ['-cf', join(this.scripts, 'program.tar'), '-C', files, 'program']);
  }

  run(script, ...values) {
    const env = { ...process.env, HOME: this.home, PATH: `${this.programs}:${process.env.PATH}` };
    return spawnSync(join(this.scripts, script), values, { env, encoding: 'utf8' });
  }

  upload(operator = OPERATOR) {
    return this.run('upload.sh', ACCOUNT, operator, CONTACT);
  }

  backup() {
    const files = join(this.home, 'copy');
    mkdirSync(files);
    writeFileSync(join(files, 'accounts.sqlite'), 'restored');
    execFileSync('tar', ['-czf', join(this.home, 'copy.tar.gz'), '-C', files, '.']);
    return join(this.home, 'copy.tar.gz');
  }

  breakConnection() {
    this.addProgram('ssh', `cd "${this.server}"\nhead -c 100 | sh -c "$2"`);
  }

  websiteAnswers(text) {
    this.addProgram('curl', `echo '${text}'`);
  }

  onServer(path) {
    return join(this.server, 'slowka', path);
  }

  get settings() {
    const script = 'set -a; source "$1"; for name in ADDRESS OPERATOR CONTACT MANAGEMENT_KEY_HASH; do printenv "SLOWKA_$name"; done';
    return execFileSync('bash', ['-c', script, 'bash', this.onServer('settings')], { encoding: 'utf8' }).trimEnd().split('\n');
  }

  get key() {
    return readFileSync(join(this.folder, 'management-key'), 'utf8');
  }

  get question() {
    return readFileSync(this.asked, 'utf8').trimEnd().split('\n');
  }
}

test('upload puts the program, an empty data folder and settings on the server', (context) => {
  const mac = new TestMac(context);
  assert.equal(mac.upload().status, 0);
  assert.equal(readFileSync(mac.login, 'utf8'), 'ala@ssh-ala.alwaysdata.net\n');
  assert.deepEqual(readdirSync(mac.onServer('')).sort(), ['data', 'program', 'settings']);
  assert.equal(readFileSync(mac.onServer('program/version'), 'utf8'), 'first');
  const [address, operator, contact, hash] = mac.settings;
  assert.deepEqual([address, operator, contact], [WEBSITE, OPERATOR, CONTACT]);
  const key = mac.key.match(KEY)[1];
  assert.equal(hash, createHash('sha256').update(key).digest('hex'));
});

for (const path of PROGRAM_SOURCES) {
  test(`a package older than ${path} is not sent`, (context) => {
    const mac = new TestMac(context);
    mac.changeSourceAfterPacking(path);
    const upload = mac.upload();
    assert.equal(upload.status, 1);
    assert.match(upload.stderr, new RegExp(basename(path)));
    assert.equal(existsSync(mac.login), false);
  });
}

test('only the owner can read the key, the settings and the data', (context) => {
  const mac = new TestMac(context);
  mac.upload();
  for (const file of [join(mac.folder, 'management-key'), mac.onServer('settings'), mac.onServer('data')]) {
    assert.equal(statSync(file).mode & 0o077, 0, file);
  }
  assert.equal(readFileSync(mac.onServer('settings'), 'utf8').includes(mac.key.split(' ')[2].trim()), false);
});

test('a new version replaces the program and keeps the data and the key', (context) => {
  const mac = new TestMac(context);
  mac.upload();
  const key = mac.key;
  writeFileSync(mac.onServer('data/accounts.sqlite'), 'accounts');
  mac.pack('second');
  assert.equal(mac.upload('Ola Nowak').status, 0);
  assert.deepEqual(readdirSync(mac.onServer('')).sort(), ['data', 'program', 'settings']);
  assert.deepEqual(readdirSync(mac.onServer('program')).sort(), ['only-second', 'start', 'version']);
  assert.equal(readFileSync(mac.onServer('data/accounts.sqlite'), 'utf8'), 'accounts');
  assert.equal(mac.settings[1], 'Ola Nowak');
  assert.equal(mac.key, key);
});

test('an interrupted upload leaves the working version alone', (context) => {
  const mac = new TestMac(context);
  mac.upload();
  mac.pack('second');
  mac.breakConnection();
  assert.notEqual(mac.upload('Ola Nowak').status, 0);
  assert.deepEqual(readdirSync(mac.onServer('')).sort(), ['data', 'program', 'settings']);
  assert.equal(readFileSync(mac.onServer('program/version'), 'utf8'), 'first');
  assert.equal(mac.settings[1], OPERATOR);
});

test('a missing, empty or damaged package is not uploaded', (context) => {
  const mac = new TestMac(context);
  mac.upload();
  const file = join(mac.scripts, 'program.tar');
  const damaged = readFileSync(file).subarray(0, 700);
  rmSync(mac.login);
  for (const breakPackage of [() => rmSync(file), () => writeFileSync(file, ''), () => writeFileSync(file, damaged)]) {
    breakPackage();
    assert.notEqual(mac.upload('Ola Nowak').status, 0);
    assert.equal(existsSync(mac.login), false);
    assert.equal(readFileSync(mac.onServer('program/version'), 'utf8'), 'first');
  }
});

test('an empty key is never uploaded', (context) => {
  const mac = new TestMac(context);
  const key = join(mac.folder, 'management-key');
  mac.addProgram('openssl', 'exit 1');
  assert.notEqual(mac.upload().status, 0);
  assert.equal(existsSync(mac.login), false);

  rmSync(join(mac.programs, 'openssl'));
  for (const damaged of ['', 'Authorization: Bearer \n']) {
    writeFileSync(key, damaged);
    assert.equal(mac.upload().status, 0);
    assert.match(mac.key, KEY);
  }
});

test('questions go to the website with the key kept out of the list of processes', (context) => {
  const mac = new TestMac(context);
  mac.upload();
  const reply = mac.run('manage.sh', 'code', 'ala+kurs@example.com');
  assert.equal(reply.status, 0);
  assert.equal(reply.stdout, 'answer\n');
  assert.equal(mac.question.at(-1), `${WEBSITE}/api/management/code`);
  assert.equal(mac.question[mac.question.indexOf('email=ala+kurs@example.com') - 1], '--data-urlencode');
  assert.ok(mac.question.includes(`Origin: ${WEBSITE}`));
  assert.ok(mac.question.includes(`@${join(mac.folder, 'management-key')}`));
  assert.equal(mac.question.some((value) => value.includes('Bearer')), false);
});

test('a copy of the server is downloaded from the website', (context) => {
  const mac = new TestMac(context);
  mac.upload();
  cpSync(join(mac.scripts, 'download-backup.sh'), join(mac.folder, 'download.sh'));
  const reply = spawnSync(join(mac.folder, 'download.sh'), { env: { PATH: `${mac.programs}:${process.env.PATH}` }, encoding: 'utf8' });
  assert.equal(reply.stdout, 'answer\n');
  assert.equal(mac.question.at(-1), `${WEBSITE}/api/management/backup`);
});

test('a copy replaces the data once and only when the website is off', (context) => {
  const mac = new TestMac(context);
  mac.upload();
  const accounts = mac.onServer('data/accounts.sqlite');
  writeFileSync(accounts, 'current');
  const copy = mac.backup();

  mac.websiteAnswers('{"isRegistrationOpen":false}');
  assert.match(mac.run('restore.sh', ACCOUNT, copy).stderr, /Strona jeszcze działa/);
  assert.equal(readFileSync(accounts, 'utf8'), 'current');

  mac.websiteAnswers('<html>404</html>');
  assert.equal(mac.run('restore.sh', ACCOUNT, copy).status, 0);
  assert.equal(readFileSync(accounts, 'utf8'), 'restored');
  assert.equal(readFileSync(mac.onServer('data-old/accounts.sqlite'), 'utf8'), 'current');

  writeFileSync(accounts, 'new');
  const second = mac.run('restore.sh', ACCOUNT, copy);
  assert.notEqual(second.status, 0);
  assert.match(second.stderr, /data-old/);
  assert.equal(readFileSync(accounts, 'utf8'), 'new');
  assert.equal(readFileSync(mac.onServer('data-old/accounts.sqlite'), 'utf8'), 'current');
});

test('an interrupted restore leaves the data alone', (context) => {
  const mac = new TestMac(context);
  mac.upload();
  mac.websiteAnswers('');
  writeFileSync(mac.onServer('data/accounts.sqlite'), 'current');
  mac.breakConnection();
  assert.notEqual(mac.run('restore.sh', ACCOUNT, mac.backup()).status, 0);
  assert.deepEqual(readdirSync(mac.onServer('')).sort(), ['data', 'program', 'settings']);
  assert.equal(readFileSync(mac.onServer('data/accounts.sqlite'), 'utf8'), 'current');
});

test('installation saves the first copy and schedules the next ones', (context) => {
  const mac = new TestMac(context);
  mac.upload();
  const copy = mac.backup();
  mac.addProgram('curl', 'exit 22');
  assert.notEqual(mac.run('install-backup.sh').status, 0);
  assert.equal(existsSync(mac.agent), false);

  mac.addProgram('curl', `cat "${copy}"`);
  for (const attempt of ['first', 'repeated']) {
    assert.equal(mac.run('install-backup.sh').status, 0, attempt);
    const copies = readdirSync(join(mac.folder, 'backups'));
    assert.equal(copies.length, 1);
    assert.deepEqual(readFileSync(join(mac.folder, 'backups', copies[0])), readFileSync(copy));
    assert.equal(existsSync(mac.agent), true);
    assert.equal(readFileSync(mac.scheduled, 'utf8').trimEnd().split('\n').at(-1), 'bootstrap');
  }
  assert.equal(existsSync(join(mac.folder, 'warning.applescript')), true);

  mac.addProgram('curl', 'exit 22');
  assert.notEqual(mac.run('install-backup.sh').status, 0);
});

test('data stays when nobody knows whether the website is off', (context) => {
  const mac = new TestMac(context);
  mac.upload();
  const accounts = mac.onServer('data/accounts.sqlite');
  writeFileSync(accounts, 'current');
  const copy = mac.backup();
  const noAnswer = 28;
  const unknownHost = 6;

  mac.addProgram('curl', `exit ${noAnswer}`);
  assert.notEqual(mac.run('restore.sh', ACCOUNT, copy).status, 0);
  assert.equal(readFileSync(accounts, 'utf8'), 'current');

  mac.addProgram('curl', `exit ${unknownHost}`);
  assert.equal(mac.run('restore.sh', ACCOUNT, copy).status, 0);
  assert.equal(readFileSync(accounts, 'utf8'), 'restored');
});

test('a file that is not a copy is not restored', (context) => {
  const mac = new TestMac(context);
  mac.upload();
  mac.websiteAnswers('');
  writeFileSync(mac.onServer('data/accounts.sqlite'), 'current');
  assert.notEqual(mac.run('restore.sh', ACCOUNT, join(mac.scripts, 'restore.sh')).status, 0);
  assert.equal(readFileSync(mac.onServer('data/accounts.sqlite'), 'utf8'), 'current');
});

test('missing words show how to use a script', (context) => {
  const mac = new TestMac(context);
  for (const reply of [mac.run('upload.sh', ACCOUNT), mac.run('manage.sh', 'code')]) {
    assert.equal(reply.status, 2);
    assert.match(reply.stderr, /^Użycie: /);
  }
  assert.equal(existsSync(mac.folder), false);
});
