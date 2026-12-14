// Tells the user Claude needs them: a question, a permission prompt, or the
// end of a turn. Three channels:
// - a Windows/OS notification (Notification API; 127.0.0.1 is a secure
//   context, so it works over plain http on localhost)
// - a short sound (Web Audio, unlocked by the user's first click)
// - a blinking tab title plus a dot on the tab icon
// When the tab is not in front: all three. When it is: only the sound, and
// only after a long turn, so short back-and-forth stays quiet.
// The pure decision lives in decideSignals(), unit-tested from Node.
(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.TeamworkAttention = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  const LONG_TURN_MS = 30000;
  const STORAGE_KEY = 'teamwork-ui.attention-enabled';

  // Which channels to fire for one attention event.
  function decideSignals({ enabled, pageInFront, workedMs }) {
    if (!enabled) return { notify: false, sound: false, visual: false };
    if (!pageInFront) return { notify: true, sound: true, visual: true };
    return { notify: false, sound: workedMs >= LONG_TURN_MS, visual: false };
  }

  class Attention {
    constructor({ faviconHref, toggleButton }) {
      this.faviconHref = faviconHref;
      this.toggleButton = toggleButton;
      this.baseTitle = document.title;
      this.enabled = localStorage.getItem(STORAGE_KEY) !== 'false';
      this.audio = null;
      this.blinkTimer = null;
      this.badgeHref = null;

      this.renderToggle();
      toggleButton.addEventListener('click', () => this.setEnabled(!this.enabled));
      // Browsers only allow sound, and reliably show the notification
      // prompt, after a user gesture: use the first click in the page.
      document.addEventListener('pointerdown', () => this.unlock(), { once: true });
      window.addEventListener('focus', () => this.clear());
      document.addEventListener('visibilitychange', () => {
        if (!document.hidden) this.clear();
      });
    }

    setBaseTitle(title) {
      this.baseTitle = title;
      if (!this.blinkTimer) document.title = title;
    }

    setEnabled(enabled) {
      this.enabled = enabled;
      localStorage.setItem(STORAGE_KEY, String(enabled));
      this.renderToggle();
      if (enabled) this.unlock();
      else this.clear();
    }

    renderToggle() {
      this.toggleButton.textContent = this.enabled ? '🔔' : '🔕';
      this.toggleButton.title = this.enabled
        ? 'Alerts on: notification, sound and blinking tab when Claude needs you. Click to mute.'
        : 'Alerts muted. Click to turn them back on.';
    }

    unlock() {
      if (!this.enabled) return;
      if (!this.audio && window.AudioContext) this.audio = new AudioContext();
      if (this.audio && this.audio.state === 'suspended') this.audio.resume();
      if (window.Notification && Notification.permission === 'default') Notification.requestPermission();
    }

    pageInFront() {
      return !document.hidden && document.hasFocus();
    }

    // title: what happened ("Question for you"); body: a short detail.
    signal({ title, body, workedMs = 0 }) {
      const decision = decideSignals({ enabled: this.enabled, pageInFront: this.pageInFront(), workedMs });
      if (decision.sound) this.playSound();
      if (decision.notify) this.notify(title, body);
      if (decision.visual) this.showVisual(title);
    }

    playSound() {
      if (!this.audio || this.audio.state !== 'running') return;
      // Two soft rising tones, ~0.35 s in total.
      const start = this.audio.currentTime;
      [660, 880].forEach((frequency, index) => {
        const oscillator = this.audio.createOscillator();
        const gain = this.audio.createGain();
        const t = start + index * 0.16;
        oscillator.type = 'sine';
        oscillator.frequency.value = frequency;
        gain.gain.setValueAtTime(0.0001, t);
        gain.gain.exponentialRampToValueAtTime(0.18, t + 0.02);
        gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.18);
        oscillator.connect(gain).connect(this.audio.destination);
        oscillator.start(t);
        oscillator.stop(t + 0.2);
      });
    }

    notify(title, body) {
      if (!window.Notification || Notification.permission !== 'granted') return;
      const notification = new Notification(`${title} · ${this.baseTitle}`, {
        body: String(body || '').slice(0, 180),
        icon: this.faviconHref,
        tag: `teamwork-${location.pathname}`,
        renotify: true,
      });
      notification.onclick = () => {
        window.focus();
        notification.close();
      };
    }

    showVisual(title) {
      this.setFaviconBadge();
      clearInterval(this.blinkTimer);
      let on = false;
      this.blinkTimer = setInterval(() => {
        on = !on;
        document.title = on ? `● ${title}` : this.baseTitle;
      }, 1000);
      document.title = `● ${title}`;
    }

    setFaviconBadge() {
      const link = document.querySelector('link[rel="icon"]');
      if (this.badgeHref) {
        link.href = this.badgeHref;
        return;
      }
      const image = new Image();
      image.onload = () => {
        const size = 64;
        const canvas = document.createElement('canvas');
        canvas.width = size;
        canvas.height = size;
        const ctx = canvas.getContext('2d');
        ctx.drawImage(image, 0, 0, size, size);
        ctx.beginPath();
        ctx.arc(size - 14, 14, 13, 0, Math.PI * 2);
        ctx.fillStyle = '#ef4444';
        ctx.fill();
        ctx.lineWidth = 3;
        ctx.strokeStyle = '#1e1e1e';
        ctx.stroke();
        this.badgeHref = canvas.toDataURL('image/png');
        if (this.blinkTimer) link.href = this.badgeHref;
      };
      image.src = this.faviconHref;
    }

    clear() {
      clearInterval(this.blinkTimer);
      this.blinkTimer = null;
      document.title = this.baseTitle;
      const link = document.querySelector('link[rel="icon"]');
      if (link) link.href = this.faviconHref;
    }
  }

  return { decideSignals, Attention, LONG_TURN_MS };
});
