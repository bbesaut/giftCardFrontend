'use strict';
// Request guards for a server that can drive a coding agent on this machine.
// Binding to 127.0.0.1 is not enough on its own: any web page open in the
// browser can still send requests to localhost. Two checks close that:
// - Host must be our own loopback host:port, which defeats DNS rebinding
//   (evil.example resolving to 127.0.0.1 still sends Host: evil.example).
// - A state-changing request that carries an Origin (every browser request
//   does) must come from our own origin. Requests without Origin come from
//   non-browser clients (the launcher hook), which are already local code.
// POST bodies must be JSON, so a cross-site <form> can never reach a handler.

function allowedHosts(port) {
  return new Set([`127.0.0.1:${port}`, `localhost:${port}`]);
}

function isAllowedHost(hostHeader, port) {
  return typeof hostHeader === 'string' && allowedHosts(port).has(hostHeader.toLowerCase());
}

function isAllowedOrigin(originHeader, port) {
  if (originHeader === undefined) return true;
  return [...allowedHosts(port)].some((host) => originHeader === `http://${host}`);
}

function isJsonContentType(contentTypeHeader) {
  return typeof contentTypeHeader === 'string' && contentTypeHeader.toLowerCase().startsWith('application/json');
}

// Returns null when the request may proceed, otherwise a short reason.
function rejectReason(req, port) {
  if (!isAllowedHost(req.headers.host, port)) return 'forbidden host';
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    if (!isAllowedOrigin(req.headers.origin, port)) return 'forbidden origin';
    if (!isJsonContentType(req.headers['content-type'])) return 'expected application/json';
  }
  return null;
}

const SECURITY_HEADERS = Object.freeze({
  'Content-Security-Policy':
    "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'",
  'X-Content-Type-Options': 'nosniff',
  'Referrer-Policy': 'no-referrer',
  'X-Frame-Options': 'DENY',
});

module.exports = { isAllowedHost, isAllowedOrigin, isJsonContentType, rejectReason, SECURITY_HEADERS };
