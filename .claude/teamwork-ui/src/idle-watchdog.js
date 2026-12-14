'use strict';
// Calls onIdle once the server has had nothing to do for idleMs: no open
// page and no running Claude process. The next /teamwork starts it again.
// idleMs <= 0 disables the watchdog.

function createIdleWatchdog({ isActive, idleMs, onIdle, checkMs = 60000, now = Date.now }) {
  if (!(idleMs > 0)) return { stop() {} };
  let idleSince = isActive() ? null : now();
  const timer = setInterval(() => {
    if (isActive()) {
      idleSince = null;
      return;
    }
    if (idleSince === null) idleSince = now();
    if (now() - idleSince >= idleMs) {
      clearInterval(timer);
      onIdle();
    }
  }, checkMs);
  timer.unref();
  return { stop: () => clearInterval(timer) };
}

module.exports = { createIdleWatchdog };
