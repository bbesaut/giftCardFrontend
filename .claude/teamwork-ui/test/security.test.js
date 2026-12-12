'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { isAllowedHost, isAllowedOrigin, isJsonContentType, rejectReason } = require('../src/security');

const PORT = 47633;
const req = (method, headers) => ({ method, headers });

test('accepts only our loopback host and port', () => {
  assert.equal(isAllowedHost('127.0.0.1:47633', PORT), true);
  assert.equal(isAllowedHost('LOCALHOST:47633', PORT), true);
  assert.equal(isAllowedHost('evil.example:47633', PORT), false);
  assert.equal(isAllowedHost('127.0.0.1:1', PORT), false);
  assert.equal(isAllowedHost(undefined, PORT), false);
});

test('accepts a missing origin (non-browser client) or our own origin', () => {
  assert.equal(isAllowedOrigin(undefined, PORT), true);
  assert.equal(isAllowedOrigin('http://127.0.0.1:47633', PORT), true);
  assert.equal(isAllowedOrigin('https://evil.example', PORT), false);
  assert.equal(isAllowedOrigin('null', PORT), false);
});

test('requires JSON content type', () => {
  assert.equal(isJsonContentType('application/json; charset=utf-8'), true);
  assert.equal(isJsonContentType('text/plain'), false);
  assert.equal(isJsonContentType(undefined), false);
});

test('rejectReason lets safe GETs through and blocks cross-site writes', () => {
  assert.equal(rejectReason(req('GET', { host: '127.0.0.1:47633', origin: 'https://evil.example' }), PORT), null);
  assert.equal(rejectReason(req('GET', { host: 'evil.example' }), PORT), 'forbidden host');
  assert.equal(
    rejectReason(req('POST', { host: '127.0.0.1:47633', origin: 'https://evil.example', 'content-type': 'application/json' }), PORT),
    'forbidden origin'
  );
  assert.equal(rejectReason(req('POST', { host: '127.0.0.1:47633', 'content-type': 'text/plain' }), PORT), 'expected application/json');
  assert.equal(rejectReason(req('POST', { host: '127.0.0.1:47633', 'content-type': 'application/json' }), PORT), null);
});
