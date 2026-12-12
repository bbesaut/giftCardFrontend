'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { decideSignals, LONG_TURN_MS } = require('../public/attention');

test('muted: nothing at all', () => {
  assert.deepEqual(decideSignals({ enabled: false, pageInFront: false, workedMs: LONG_TURN_MS * 10 }), {
    notify: false,
    sound: false,
    visual: false,
  });
});

test('tab in the background: notification, sound and blinking tab', () => {
  assert.deepEqual(decideSignals({ enabled: true, pageInFront: false, workedMs: 0 }), { notify: true, sound: true, visual: true });
});

test('tab in front: silent after a short turn', () => {
  assert.deepEqual(decideSignals({ enabled: true, pageInFront: true, workedMs: LONG_TURN_MS - 1 }), {
    notify: false,
    sound: false,
    visual: false,
  });
});

test('tab in front: sound only after a long turn', () => {
  assert.deepEqual(decideSignals({ enabled: true, pageInFront: true, workedMs: LONG_TURN_MS }), { notify: false, sound: true, visual: false });
});
