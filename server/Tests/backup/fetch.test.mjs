import assert from 'node:assert/strict';
import { execFileSync, spawn, spawnSync } from 'node:child_process';
import { once } from 'node:events';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, utimesSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';

const SCRIPTS = join(import.meta.dirname, '../../backup');
const SCRIPT = join(SCRIPTS, 'fetch.sh');
const SECONDS_IN_DAY = 24 * 60 * 60;
const COPY_NAME = /^slowka-\d{4}-\d{2}-\d{2}\.tar\.gz$/;

class TestMac {
  constructor(context) {
    this.home = mkdtempSync(join(tmpdir(), 'slowka-backup-tests-'));
    context.after(() => rmSync(this.home, { recursive: true }));
    this.folder = join(this.home, 'Library/Application Support/Slowka Server');
    this.copies = join(this.folder, 'backups');
    this.programs = join(this.home, 'programs');
    this.asked = join(this.home, 'asked');
    this.warned = join(this.home, 'warned');
    this.excluded = join(this.home, 'excluded');
    for (const folder of [this.copies, this.programs, join(this.home, 'data')]) mkdirSync(folder, { recursive: true });
    for (const script of ['fetch.sh', 'download.sh']) cpSync(join(SCRIPTS, script), join(this.folder, script));
    this.addProgram('tmutil', `echo "$@" > "${this.excluded}"`);
    this.warningIsClosed(true);
  }

  warningIsClosed(closed) {
    this.addProgram('osascript', `echo warning >> "${this.warned}"\nexit ${closed ? 0 : 1}`);
  }

  addProgram(name, script) {
    writeFileSync(join(this.programs, name), `#!/bin/bash\n${script}\n`, { mode: 0o755 });
  }

  serverAnswers(file, status = 0) {
    this.addProgram('ssh', `echo asked >> "${this.asked}"\ncat "${file}"\nexit ${status}`);
  }

  archive(...names) {
    const data = join(this.home, 'data');
    for (const name of names) writeFileSync(join(data, name), 'x'.repeat(100_000));
    const file = join(this.home, 'copy.tar.gz');
    execFileSync('tar', ['-C', data, '-czf', file, '.']);
    return file;
  }

  get env() {
    return { ...process.env, HOME: this.home, PATH: `${this.programs}:${process.env.PATH}` };
  }

  run(...values) {
    return spawnSync(join(this.folder, 'fetch.sh'), values, { env: this.env, encoding: 'utf8' });
  }

  fetch(...values) {
    return this.run(...values).status;
  }

  async fetchTwiceAtOnce() {
    const runs = [1, 2].map(() => spawn(join(this.folder, 'fetch.sh'), ['now'], { env: this.env, stdio: 'ignore' }));
    const exits = await Promise.all(runs.map((run) => once(run, 'exit')));
    return exits.map(([status]) => status).sort();
  }

  age(file, days) {
    const time = Date.now() / 1000 - days * SECONDS_IN_DAY;
    utimesSync(file, time, time);
  }

  addCopy(name, days) {
    writeFileSync(join(this.copies, name), '');
    this.age(join(this.copies, name), days);
  }

  get savedCopies() {
    return readdirSync(this.copies);
  }
}

test('one copy is saved every day', (context) => {
  const mac = new TestMac(context);
  mac.serverAnswers(mac.archive('accounts.sqlite'));
  assert.equal(mac.fetch(), 0);
  assert.equal(mac.savedCopies.length, 1);
  assert.match(mac.savedCopies[0], COPY_NAME);
  rmSync(mac.asked);
  assert.equal(mac.fetch(), 0);
  assert.equal(existsSync(mac.asked), false);
});

test('installation always asks the server and keeps the earlier copy when that fails', (context) => {
  const mac = new TestMac(context);
  mac.serverAnswers(mac.archive('accounts.sqlite'));
  mac.fetch();
  const copies = mac.savedCopies;
  mac.serverAnswers('/dev/null', 255);
  assert.equal(mac.fetch('now'), 1);
  assert.deepEqual(mac.savedCopies, copies);
});

test('a missing folder of copies comes back and stays out of Time Machine', (context) => {
  const mac = new TestMac(context);
  mac.serverAnswers(mac.archive('accounts.sqlite'));
  rmSync(mac.copies, { recursive: true });
  assert.equal(mac.fetch(), 0);
  assert.equal(mac.savedCopies.length, 1);
  assert.equal(readFileSync(mac.excluded, 'utf8'), `addexclusion ${mac.copies}\n`);
});

test('copies are deleted a week before they are 30 days old, even when the server does not answer', (context) => {
  const mac = new TestMac(context);
  mac.serverAnswers('/dev/null', 255);
  mac.addCopy('slowka-2026-01-01.tar.gz', 23.1);
  mac.addCopy('slowka-2026-01-03.tar.gz', 22.9);
  mac.addCopy('unfinished.abcdef', 23.1);
  mac.fetch();
  assert.deepEqual(mac.savedCopies, ['slowka-2026-01-03.tar.gz']);
});

test('a broken, incomplete or empty answer is not kept as a copy', (context) => {
  const mac = new TestMac(context);
  const file = mac.archive('accounts.sqlite');
  const incomplete = join(mac.home, 'incomplete');
  writeFileSync(incomplete, execFileSync('head', ['-c', '120', file]));
  const answers = [[file, 255], [incomplete, 0], ['/dev/null', 0], [SCRIPT, 0]];
  for (const [answer, status] of answers) {
    mac.serverAnswers(answer, status);
    assert.equal(mac.fetch(), 1);
    assert.deepEqual(mac.savedCopies, []);
  }
});

test('the reason given by the server is reported', (context) => {
  const mac = new TestMac(context);
  const refusal = join(mac.home, 'refusal');
  writeFileSync(refusal, '{"error":{"message":"Ten klucz nie pozwala zarządzać serwerem."}}');
  mac.serverAnswers(refusal, 22);
  assert.match(mac.run().stderr, /Ten klucz nie pozwala zarządzać serwerem/);
});

test('an archive without accounts is not kept as a copy', (context) => {
  const mac = new TestMac(context);
  mac.serverAnswers(mac.archive('other.sqlite'));
  assert.equal(mac.fetch(), 1);
  assert.deepEqual(mac.savedCopies, []);
});

test('a failed attempt does not spoil another one that runs at the same time', async (context) => {
  const mac = new TestMac(context);
  const file = mac.archive('accounts.sqlite');
  const first = join(mac.home, 'first');
  mac.addProgram('ssh', `if mkdir "${first}"; then sleep 0.5; exit 255; fi\nsleep 1\ncat "${file}"`);
  assert.deepEqual(await mac.fetchTwiceAtOnce(), [0, 1]);
  assert.equal(mac.savedCopies.length, 1);
  assert.match(mac.savedCopies[0], COPY_NAME);
});

test('a warning appears once a day, from the second day of failures', (context) => {
  const mac = new TestMac(context);
  const failing = join(mac.folder, 'failing');
  mac.serverAnswers('/dev/null', 255);
  mac.fetch();
  mac.fetch();
  assert.equal(existsSync(mac.warned), false);
  mac.age(failing, 1.1);
  mac.fetch();
  assert.equal(existsSync(mac.warned), true);
  rmSync(mac.warned);
  mac.fetch();
  assert.equal(existsSync(mac.warned), false);
  mac.serverAnswers(mac.archive('accounts.sqlite'));
  assert.equal(mac.fetch(), 0);
  assert.equal(existsSync(failing), false);
});

test('a warning that nobody closed comes back at the next attempt', (context) => {
  const mac = new TestMac(context);
  mac.serverAnswers('/dev/null', 255);
  mac.fetch();
  mac.age(join(mac.folder, 'failing'), 1.1);
  mac.warningIsClosed(false);
  assert.equal(mac.fetch(), 1);
  mac.warningIsClosed(true);
  mac.fetch();
  mac.fetch();
  assert.equal(readFileSync(mac.warned, 'utf8'), 'warning\n'.repeat(2));
});
