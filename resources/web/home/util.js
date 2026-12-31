import { $ } from '/scripts.js?v=2';

export const root = document.documentElement;
export const clamp = (v, lo = 0, hi = 1) => Math.min(Math.max(v, lo), hi);
export const mix = (a, b, t) => a + (b - a) * t;
export const ramp = (v, a, b) => clamp((v - a) / (b - a));
export const smooth = (t) => t * t * (3 - 2 * t);
export const smoother = (t) => t * t * t * (t * (t * 6 - 15) + 10);
export const outBack = (t) => 1 + 2.4 * (t - 1) ** 3 + 1.4 * (t - 1) ** 2;
export const damp = (from, to, rate, dt) => mix(from, to, 1 - Math.exp(-rate * dt));

/* Page positions, measured once per layout change so scrolling never forces a reflow. */
export const layout = { journeyEnd: 1, dayTop: 1, vh: innerHeight };

export function measure() {
    const journey = $('.journey');
    layout.vh = innerHeight;
    layout.journeyEnd = journey.offsetTop + journey.offsetHeight - innerHeight;
    layout.dayTop = $('.day').getBoundingClientRect().top + scrollY;
}

/* How far through the opening the page is scrolled, 0 to 1. */
export const progress = () => clamp(scrollY / Math.max(layout.journeyEnd, 1));
