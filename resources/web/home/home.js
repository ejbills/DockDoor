import { $, $$, reduceMotion } from '/scripts.js?v=2';
import { layout, measure, progress, root } from './util.js?v=2';

/* The nav, the browser's own bars and the overscroll area all follow the sky. */
function initTone() {
    const themeColor = $('meta[name="theme-color"]');
    const colors = { day: '#8ccbf9', night: '#0d0e20', end: '#e8eef4' };
    let last;
    const update = () => {
        const dark = root.classList.contains('magic') ? progress() >= 0.4 : scrollY >= layout.vh - 60;
        let tone = dark ? 'night' : 'day';
        if (scrollY > layout.dayTop - layout.vh * 0.42) tone = 'end';
        if (tone === last) return;
        last = tone;
        root.dataset.tone = tone;
        themeColor.content = colors[tone];
    };
    const refresh = () => { measure(); update(); };
    addEventListener('scroll', update, { passive: true });
    addEventListener('resize', refresh);
    new ResizeObserver(refresh).observe(document.body);
    refresh();
}

/* Calls fn with the current time on every frame a clip is playing. */
function followClip(video, fn) {
    let raf = 0;
    const tick = () => {
        fn(video.currentTime);
        raf = video.paused ? 0 : requestAnimationFrame(tick);
    };
    video.addEventListener('play', () => { raf ||= requestAnimationFrame(tick); });
}

/* The keycaps press at the moments the selection moves in switcher.mp4. */
function initKeys() {
    const option = $('#key-option');
    const tab = $('#key-tab');
    const presses = [0.62, 1.44, 2.32, 3.19];
    followClip($('#switcher-clip'), (t) => {
        option.classList.toggle('is-down', t > 0.4 && t < 4.6);
        tab.classList.toggle('is-down', presses.some((p) => t > p && t < p + 0.2));
    });
}

const phone = matchMedia('(max-width: 640px)');

/* data-pan holds "seconds position" pairs. On phones the cropped clip pans through them. */
function initPans() {
    $$('video[data-pan]').forEach((video) => {
        const stops = video.dataset.pan.split(',').map((stop) => stop.trim().split(' ').map(Number));
        let last;
        followClip(video, (t) => {
            const [, pan] = stops.findLast(([at]) => t >= at);
            if (pan === last || !phone.matches) return;
            last = pan;
            video.parentNode.style.setProperty('--pan', pan);
        });
    });
}

function initGallery() {
    const strip = $('.strip');
    const [prev, next] = $$('.strip-nav button');
    const step = (dir) => {
        const [first, second] = strip.children;
        strip.scrollBy({ left: dir * (second.offsetLeft - first.offsetLeft), behavior: reduceMotion ? 'auto' : 'smooth' });
    };
    const sync = () => {
        prev.disabled = strip.scrollLeft < 8;
        next.disabled = strip.scrollLeft > strip.scrollWidth - strip.clientWidth - 8;
    };
    prev.addEventListener('click', () => step(-1));
    next.addEventListener('click', () => step(1));
    strip.addEventListener('scroll', sync, { passive: true });
    addEventListener('resize', sync);
    sync();
}

function initLooks() {
    const tabs = $$('.segmented [role="tab"]');
    const select = (chosen) => tabs.forEach((tab) => {
        const on = tab === chosen;
        tab.setAttribute('aria-selected', String(on));
        tab.tabIndex = on ? 0 : -1;
        document.getElementById(tab.getAttribute('aria-controls')).hidden = !on;
    });
    tabs.forEach((tab, i) => {
        tab.addEventListener('click', () => select(tab));
        tab.addEventListener('keydown', (e) => {
            if (e.key !== 'ArrowLeft' && e.key !== 'ArrowRight') return;
            e.preventDefault();
            const other = tabs[(i + 1) % tabs.length];
            select(other);
            other.focus();
        });
    });
}

/* Clips are fetched whole and attached as blobs: Safari asks the CDN for byte ranges and rejects the replies. */
function initClip(video) {
    let loading;
    let shown = false;
    let held = reduceMotion;
    const load = () => {
        const src = video.getAttribute('src');
        loading ??= fetch(src)
            .then((r) => (r.ok ? r.blob() : Promise.reject(new Error(r.status))))
            .then((blob) => { video.src = URL.createObjectURL(blob); })
            .catch(() => video.load());
        return loading;
    };
    const sync = async () => {
        if (!shown || held) {
            video.pause();
            return;
        }
        await load();
        if (shown && !held) video.play().catch(() => {});
    };

    const toggle = document.createElement('button');
    toggle.type = 'button';
    toggle.innerHTML = '<svg width="14" height="14" viewBox="0 0 14 14" fill="currentColor" aria-hidden="true"><path d="M3 2h2.6v10H3zM8.4 2H11v10H8.4z"/><path d="M4 1.8v10.4a.6.6 0 0 0 .9.5l8-5.2a.6.6 0 0 0 0-1l-8-5.2a.6.6 0 0 0-.9.5z"/></svg>';
    const label = () => {
        toggle.className = `clip-toggle${video.paused ? ' is-paused' : ''}`;
        toggle.setAttribute('aria-label', video.paused ? 'Play video' : 'Pause video');
    };
    toggle.addEventListener('click', () => {
        held = !video.paused;
        sync();
    });
    const reveal = () => video.classList.add('is-on');
    video.addEventListener('playing', () => {
        if (video.requestVideoFrameCallback) video.requestVideoFrameCallback(reveal);
        else reveal();
    });
    video.addEventListener('play', label);
    video.addEventListener('pause', label);
    label();
    video.after(toggle);

    return {
        load,
        show(next) {
            if (next === shown) return;
            shown = next;
            sync();
        },
    };
}

function initClips() {
    const clips = new Map($$('.screen > video').map((video) => [video, initClip(video)]));
    /* A screen ahead, clips are fetched and pictures decoded, so neither pops in on arrival. */
    const near = new IntersectionObserver((entries) => entries.forEach((e) => {
        if (!e.isIntersecting) return;
        near.unobserve(e.target);
        if (clips.has(e.target)) clips.get(e.target).load();
        else e.target.decode().catch(() => {});
    }), { rootMargin: '100% 50%' });
    const visible = new IntersectionObserver((entries) => entries.forEach((e) => {
        clips.get(e.target).show(e.isIntersecting);
    }), { threshold: 0.6 });
    $$('.screen > img, .screen > video').forEach((media) => near.observe(media));
    clips.forEach((_, video) => visible.observe(video));
}

/* The capture in the opening sits over its poster and starts again each time it is reached. */
function initStageClip() {
    const video = $('#stage-clip');
    const clip = initClip(video);
    let on = false;
    return {
        load: clip.load,
        show(next) {
            if (next === on) return;
            on = next;
            clip.show(on);
            if (on) return;
            video.classList.remove('is-on');
            if (video.readyState) video.currentTime = 0;
        },
    };
}

let toastTimer;
function toast(text) {
    const el = $('#toast');
    el.textContent = text;
    el.classList.add('is-shown');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.remove('is-shown'), 2600);
}

function initDownload() {
    const sheet = $('#download-sheet');
    const copy = (text, message) => navigator.clipboard.writeText(text).then(() => toast(message), () => toast(text));

    $$('.download-link').forEach((link) => link.addEventListener('click', () => sheet.showModal()));
    sheet.addEventListener('click', (e) => {
        if (e.target === sheet) sheet.close();
    });

    $$('.copy-cmd').forEach((button) => {
        const icon = $('use', button);
        button.addEventListener('click', () => {
            copy(button.dataset.copy, 'Copied. Paste it into Terminal to install.');
            icon.setAttribute('href', '#i-check');
            setTimeout(() => icon.setAttribute('href', '#i-copy'), 1800);
        });
    });

    const url = $('link[rel="canonical"]').href;
    $$('.send-link').forEach((button) => button.addEventListener('click', () => {
        const copyLink = () => copy(url, 'Link copied. Open it on your Mac.');
        if (!navigator.share) copyLink();
        else navigator.share({ title: 'DockDoor for Mac', url }).catch((error) => { if (error.name !== 'AbortError') copyLink(); });
    }));
}

function plainStage(clip) {
    root.classList.remove('magic');
    new IntersectionObserver(([e]) => clip.show(e.isIntersecting), { threshold: 0.35 }).observe($('.desktop'));
}

initTone();
initKeys();
initPans();
initGallery();
initLooks();
initClips();
initDownload();

const stageClip = initStageClip();
if (root.classList.contains('magic')) {
    import('./opening.js?v=2')
        .then(({ open }) => open(stageClip))
        .catch((error) => { console.warn(error); plainStage(stageClip); });
} else plainStage(stageClip);
