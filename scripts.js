export const $ = (s, r = document) => r.querySelector(s);
export const $$ = (s, r = document) => Array.from(r.querySelectorAll(s));
export const reduceMotion = matchMedia('(prefers-reduced-motion: reduce)').matches;

function initNav() {
    const button = $('#nav-menu');
    const links = $('#nav-links');
    const set = (open) => {
        button.setAttribute('aria-expanded', String(open));
        button.setAttribute('aria-label', open ? 'Close menu' : 'Open menu');
        links.classList.toggle('is-open', open);
    };
    button.addEventListener('click', () => set(!links.classList.contains('is-open')));
    links.addEventListener('click', (e) => {
        if (e.target.closest('a')) set(false);
    });
    document.addEventListener('keydown', (e) => {
        if (e.key !== 'Escape' || !links.classList.contains('is-open')) return;
        set(false);
        button.focus();
    });
    document.addEventListener('pointerdown', (e) => {
        if (!e.target.closest('.nav')) set(false);
    });
}

initNav();
