'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { createIdleWatchdog } = require('../src/idle-watchdog');

const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

test('fires once after the idle period', async () => {
  let fired = 0;
  createIdleWatchdog({ isActive: () => false, idleMs: 30, checkMs: 5, onIdle: () => fired++ });
  await wait(80);
  assert.equal(fired, 1);
});

test('activity resets the idle clock', async () => {
  let active = true;
  let fired = 0;
  const watchdog = createIdleWatchdog({ isActive: () => active, idleMs: 40, checkMs: 5, onIdle: () => fired++ });
  await wait(60);
  assert.equal(fired, 0);
  active = false;
  await wait(20);
  assert.equal(fired, 0);
  await wait(60);
  assert.equal(fired, 1);
  watchdog.stop();
});

test('is disabled when idleMs is 0', async () => {
  let fired = 0;
  createIdleWatchdog({ isActive: () => false, idleMs: 0, checkMs: 5, onIdle: () => fired++ });
  await wait(30);
  assert.equal(fired, 0);
});
