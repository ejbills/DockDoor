import * as T from './three.min.js?v=2';
import { $, $$ } from '/scripts.js?v=2';
import { clamp, damp, layout, measure, mix, outBack, progress, ramp, root, smooth, smoother } from './util.js?v=2';
import { buildDust, buildWindows } from './drift.js?v=2';
import { buildFace } from './face.js?v=2';
import { buildSky } from './sky.js?v=2';

/* Scroll beats of the opening, as fractions of the journey. */
const BEAT = {
    copyOut: [0.015, 0.11],
    rise: [0, 0.17],
    door: [0.15, 0.42],
    fly: [0.23, 0.53],
    lostIn: [0.5, 0.56],
    lostOut: [0.62, 0.67],
    gather: [0.63, 0.81],
    foundIn: [0.74, 0.82],
    desktop: [0.8, 0.855],
    shade: [0.85, 0.89],
    play: 0.87,
    rest: 0.9,
};

/* Thumbnail boxes inside previews-poster.webp (2000 x 670). */
const SHOT = { w: 2000, y: 319, tw: 367, th: 233.5, x: [358, 763.2, 1168.6, 1573.8] };

const HALF = Math.tan((15 * Math.PI) / 180);
const CAM_Z = 2 / HALF;
const END_Z = -2;

/* Light the plastic with a few softboxes instead of an HDR file. */
function light(scene, renderer) {
    const env = new T.Scene();
    const glow = (color, power, side) => new T.MeshBasicMaterial({ color: new T.Color(color).multiplyScalar(power), side });
    const panel = (color, power, w, h, ...at) => {
        const mesh = new T.Mesh(new T.PlaneGeometry(w, h), glow(color, power, T.DoubleSide));
        mesh.position.set(...at);
        mesh.lookAt(0, 0, 0);
        env.add(mesh);
    };
    env.add(new T.Mesh(new T.SphereGeometry(20, 24, 16), glow('#BFD3E6', 0.85, T.BackSide)));
    panel('#FFFFFF', 7, 9, 5, -5, 9, 7);
    panel('#FFE3B8', 3.4, 5, 9, 11, 1, 5);
    panel('#9FD2FF', 2.6, 5, 9, -11, 0, 4);
    panel('#FFC0AE', 1.6, 12, 4, 0, -10, 5);
    const pmrem = new T.PMREMGenerator(renderer);
    scene.environment = pmrem.fromScene(env, 0.03).texture;
    pmrem.dispose();

    const key = new T.DirectionalLight('#FFF6E8', 1.5);
    key.position.set(-2.2, 3.6, 5.2);
    key.castShadow = true;
    key.shadow.mapSize.set(1024, 1024);
    key.shadow.radius = 5;
    key.shadow.intensity = 0.55;
    key.shadow.bias = -0.0006;
    key.shadow.normalBias = 0.02;
    Object.assign(key.shadow.camera, { left: -2.6, right: 2.6, top: 2.6, bottom: -2.6, near: 0.5, far: 14 });
    scene.add(key, key.target);
}

function glideTo(top, duration) {
    const from = scrollY;
    const start = performance.now();
    let live = true;
    const stop = () => { live = false; };
    ['wheel', 'touchstart', 'keydown', 'pointerdown'].forEach((n) => addEventListener(n, stop, { once: true, passive: true }));
    const step = (now) => {
        if (!live) return;
        const t = clamp((now - start) / duration);
        const e = t < 0.5 ? 2 * t * t : 1 - (-2 * t + 2) ** 2 / 2;
        scrollTo({ top: mix(from, top, e), behavior: 'instant' });
        if (t < 1) requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
}

export async function open(clip) {
    const canvas = $('#sky');
    const renderer = new T.WebGLRenderer({ canvas, antialias: true, alpha: true, stencil: true, powerPreference: 'high-performance' });
    renderer.toneMapping = T.NeutralToneMapping;
    renderer.toneMappingExposure = 1.06;
    renderer.shadowMap.enabled = true;
    renderer.setClearColor(0x000000, 0);
    canvas.addEventListener('webglcontextlost', () => root.classList.remove('magic'));

    const scene = new T.Scene();
    const camera = new T.PerspectiveCamera(30, 1, 0.05, 60);
    const sky = buildSky(renderer, camera);
    const face = buildFace(sky.portal);
    const dust = buildDust();
    const windows = await buildWindows();
    light(scene, renderer);
    renderer.initTexture(windows[0].uniforms.uTex.value);

    const drifting = [dust.points, dust.lines, ...windows.map((w) => w.mesh)];
    scene.add(sky.mesh, face.group, ...drifting);
    const reveal = (objects, visible) => objects.forEach((o) => { o.visible = visible; });

    const el = {
        copy: $('.hero-copy'),
        knock: $('.knock'),
        lost: $('.beat-lost'),
        found: $('.beat-found'),
        desktop: $('.desktop'),
        shade: $('.stage-shade'),
        still: $('#night'),
    };
    const written = new Map();
    const put = (node, prop, value) => {
        const id = node.className + prop;
        if (written.get(id) === value) return;
        written.set(id, value);
        node.style[prop] = value;
    };

    const slots = $$('[data-face]').map((node) => ({ node, asleep: node.dataset.face === 'sleep', x: 0, y: 0, near: false }));

    let W = 1;
    let H = 1;
    let ratio = 1;
    let host = null;
    const hero = { x: 0, room: 0, max: 0 };
    const shot = { left: 0, top: 0, width: 1 };

    /* One small renderer: full screen for the opening, then it moves into each face's spot. */
    const moveTo = (slot) => {
        host = slot;
        (slot ? slot.node : document.body).append(canvas);
        if (slot) {
            const r = slot.node.getBoundingClientRect();
            slot.x = r.left + r.width / 2;
            slot.y = r.top + scrollY + r.height / 2;
        }
        W = canvas.clientWidth;
        H = canvas.clientHeight;
        const sharp = clamp(devicePixelRatio || 1, 1.5, 2);
        ratio = slot ? sharp : clamp(Math.sqrt(3.4e6 / (W * H)), 1, W < 700 ? sharp : 1.5);
        renderer.setPixelRatio(ratio);
        renderer.setSize(W, H, false);
        renderer.getDrawingBufferSize(sky.res);
        camera.aspect = W / H;
        camera.updateProjectionMatrix();
    };

    let painted = '';
    const paintNight = () => {
        const id = `${Math.round(W / 60)}x${Math.round(H / 160)}`;
        if (id === painted) return;
        painted = id;
        sky.paintNight();
        sky.set(true, 1, 0, 0);
        reveal([face.group, ...drifting], false);
        sky.mesh.visible = true;
        renderer.render(scene, camera);
        el.still.width = sky.res.x;
        el.still.height = sky.res.y;
        el.still.getContext('2d', { alpha: false }).drawImage(canvas, 0, 0);
    };

    const resize = () => {
        measure();
        const d = el.desktop;
        shot.width = d.offsetWidth;
        shot.left = d.offsetLeft;
        shot.top = d.offsetTop;
        const was = host;
        moveTo(null);
        /* On a phone held sideways the face peeks up beside the copy instead of below it. */
        const beside = el.copy.offsetWidth < W * 0.8;
        hero.x = beside ? W * 0.79 : W / 2;
        hero.room = beside ? H * 0.66 : Math.max(H - el.copy.offsetTop - el.copy.offsetHeight - 34, 190);
        hero.max = beside ? W * 0.36 : Math.min(W * 0.9, H * 0.6);
        paintNight();
        if (was) moveTo(was);
        wake();
    };

    const pointer = { x: innerWidth / 2, y: innerHeight * 0.35, seen: false, at: -9 };
    addEventListener('pointermove', (e) => {
        if (e.pointerType === 'touch') return;
        pointer.x = e.clientX;
        pointer.y = e.clientY;
        pointer.seen = true;
        pointer.at = performance.now() / 1000;
    }, { passive: true });

    let hover = false;
    let happy = false;
    let hop = -9;
    el.knock.addEventListener('pointerenter', () => { hover = true; });
    el.knock.addEventListener('pointerleave', () => { hover = false; });
    el.knock.addEventListener('focus', () => { hover = el.knock.matches(':focus-visible'); });
    el.knock.addEventListener('blur', () => { hover = false; });
    el.knock.addEventListener('click', () => glideTo(layout.journeyEnd, 6200));
    $$('.download-link, .send-link').forEach((button) => {
        button.addEventListener('pointerenter', () => { happy = true; hop = performance.now() / 1000; });
        button.addEventListener('pointerleave', () => { happy = false; });
    });

    let running = false;
    let raf = 0;
    let p = 0;
    let lastP = 0;
    let lastT = 0;
    let introStart = null;
    let scrollAt = -9;
    let frames = 0;
    let blinkAt = 2.6;
    let blinkTwice = false;
    const look = { x: 0, y: 0 };
    const state = { door: 0, smile: 0, blink: -9, camX: 0, camY: 0, speed: 0 };

    /* The page elements that take part in the opening. */
    function stage(landed) {
        const out = smooth(ramp(p, ...BEAT.copyOut));
        put(el.copy, 'opacity', 1 - out);
        put(el.copy, 'transform', `translate3d(0,${(-out * H * 0.2).toFixed(1)}px,0)`);
        put(el.copy, 'visibility', out >= 1 ? 'hidden' : 'visible');
        const lostIn = smooth(ramp(p, ...BEAT.lostIn));
        const lostOut = smooth(ramp(p, ...BEAT.lostOut));
        put(el.lost, 'opacity', lostIn * (1 - lostOut));
        put(el.lost, 'transform', `translate(-50%,-50%) scale(${(mix(0.86, 1, lostIn) + lostOut * 0.12).toFixed(4)})`);
        const found = smooth(ramp(p, ...BEAT.foundIn));
        put(el.found, 'opacity', found);
        put(el.found, 'transform', `translate3d(0,${((1 - found) * 34).toFixed(1)}px,0)`);
        put(el.found, 'visibility', found > 0 ? 'visible' : 'hidden');
        put(el.desktop, 'opacity', landed);
        put(el.desktop, 'visibility', landed > 0 ? 'visible' : 'hidden');
        put(el.shade, 'opacity', smooth(ramp(p, ...BEAT.shade)));
        if (p > 0.45) clip.load();
        clip.show(p > BEAT.play && scrollY < layout.journeyEnd + layout.vh);
    }

    /* Points the eyes, runs blinks and the smile, and returns how open the lids are. */
    function eyes(now, t, dt, cx, cy, asleep, focus) {
        let ex;
        let ey;
        if (asleep) {
            ex = 0;
            ey = -0.35;
        } else if (introStart > 0 && t > 0.7 && t < 1.7) {
            ex = t < 1.15 ? -1 : 1;
            ey = 0.25;
        } else if (pointer.seen) {
            ex = clamp((pointer.x - cx) / (innerWidth * 0.36), -1, 1);
            ey = clamp((cy - pointer.y) / (innerHeight * 0.42), -1, 1);
        } else {
            ex = Math.sin(now * 0.55) * 0.8;
            ey = 0.2 + Math.sin(now * 0.37) * 0.4;
        }
        look.x = damp(look.x, ex * focus, 7, dt);
        look.y = damp(look.y, ey * focus, 7, dt);
        if (t > blinkAt) {
            blinkAt = t + (blinkTwice ? 0.26 : 2.2 + Math.random() * 3.6);
            blinkTwice = !blinkTwice && Math.random() < 0.3;
            state.blink = now;
        }
        const b = now - state.blink;
        state.smile = damp(state.smile, happy || hover ? 1 : 0, 9, dt);
        return b < 0.17 ? Math.abs(b - 0.085) / 0.085 : 1;
    }

    const bob = (now) => Math.sin(now * 1.25) * 0.012 + (now - hop < 0.7 ? Math.sin(((now - hop) / 0.7) * Math.PI) * 0.07 : 0);

    /* The face on its own, asleep by Privacy and awake by Download. */
    function drawSlot(now, t, dt) {
        const { asleep, x, y } = host;
        const size = 4 / 1.28 / 2;
        const lids = eyes(now, t, dt, x, y - scrollY, asleep, 1);
        reveal([sky.mesh, ...drifting], false);
        face.group.visible = true;
        face.group.scale.setScalar(size);
        face.group.position.set(0, (asleep ? Math.sin(now * 0.9) * 0.02 : bob(now)) * size, 0);
        camera.position.set(0, 0, CAM_Z);
        face.pose({ look, lids, door: 0, glow: 0, night: asleep ? 1 : 0, sleep: asleep, smile: state.smile });
        renderer.render(scene, camera);
    }

    /* Windows: adrift, then lined up over the thumbnails in the real capture. */
    function drawWindows(now, { gather, landed, glow, stencil }) {
        const show = state.door > 0.02 && landed < 1;
        const wideness = clamp(camera.aspect / 1.5, 0.45, 1.15);
        const spread = mix(0.5, 1, smooth(ramp(p, BEAT.fly[0], BEAT.fly[1] + 0.02)));
        windows.forEach((w, i) => {
            w.mesh.visible = show;
            if (!show) return;
            const lands = w.home >= 0;
            const g = smoother(clamp((gather - w.delay) / (1 - 0.24)));
            const drift = 1 - g;
            const halfH = HALF * w.d;
            const halfW = halfH * camera.aspect;
            let width = w.w * 2 * halfH * 1.6 * mix(wideness, 1, 0.35);
            let x = w.x * halfW * spread + Math.sin(now * 0.42 + i * 2.1) * 0.05 * drift;
            let y = w.y * halfH * spread + Math.sin(now * 0.53 + i * 1.3) * 0.06 * drift;
            let z = END_Z - w.d;
            let alpha = 1;
            if (lands) {
                const d = 6;
                const u = (2 * HALF * d) / H;
                const k = shot.width / SHOT.w;
                x = mix(x, (shot.left + (SHOT.x[w.home] + SHOT.tw / 2) * k - W / 2) * u, g);
                y = mix(y, (H / 2 - (shot.top + (SHOT.y + SHOT.th / 2) * k)) * u, g) + Math.sin(g * Math.PI) * 0.12;
                z = mix(z, END_Z - d, g);
                width = mix(width, SHOT.tw * k * u, g);
            } else {
                const away = smooth(ramp(gather, 0, 0.6));
                x *= 1 + away * 0.4;
                y *= 1 + away * 1.3;
                z -= away * 3;
                alpha = 1 - away;
            }
            w.mesh.visible = alpha > 0.01;
            w.mesh.position.set(x, y, z);
            w.mesh.rotation.set((w.r[0] + Math.sin(now * 0.4 + i) * 0.04) * drift, (w.r[1] + Math.cos(now * 0.33 + i) * 0.06) * drift, w.r[2] * drift);
            w.mesh.scale.setScalar(width);
            w.mesh.material.stencilFunc = stencil;
            w.uniforms.uAlpha.value = alpha * (1 - glow);
            w.uniforms.uFx.value = lands ? 1 - smooth(ramp(g, 0.6, 1)) : 1;
            w.uniforms.uDim.value = mix(1, 0.76, lands ? landed : 0);
        });
    }

    function drawJourney(now, t, dt) {
        const full = Math.min(1.2, 0.86 * 2 * camera.aspect);
        const fly = smoother(ramp(p, ...BEAT.fly));
        const camZ = mix(CAM_Z, END_Z, fly);
        const crossed = camZ + 0.02 * full < ((0.56 * full) / (HALF * Math.max(1, camera.aspect))) * 0.85;
        const gather = ramp(p, ...BEAT.gather);
        const landed = ramp(p, ...BEAT.desktop);

        /* The face peeks over the bottom edge, looks around, then rises to the middle. */
        const heroSize = clamp(hero.room / 0.82, Math.min(240, hero.max), hero.max);
        const rise = smooth(ramp(p, ...BEAT.rise));
        const peek = t < 0.75 ? 0.52 * outBack(t / 0.75)
            : t < 1.5 ? 0.52
                : mix(0.52, 1, outBack(clamp((t - 1.5) / 0.65)));
        const size = mix((heroSize * 2) / H, full, rise);
        const cx = mix(hero.x, W / 2, rise);
        const cy = mix(H + heroSize / 2 - heroSize * 0.82 * peek, H / 2, rise);

        state.door = damp(state.door, Math.max(smooth(ramp(p, ...BEAT.door)), hover && p < 0.2 ? 0.1 : 0), 11, dt);
        const glow = ramp(state.door, 0, 0.05) * (1 - smooth(ramp(state.door, 0.16, 0.62)));

        face.group.visible = !crossed;
        if (!crossed) {
            const lids = eyes(now, t, dt, cx, cy, false, 1 - smooth(ramp(p, 0.08, 0.17)));
            face.group.position.set(((cx - W / 2) * 4) / H, ((H / 2 - cy) * 4) / H + bob(now) * size, 0);
            face.group.scale.setScalar(size);
            face.pose({ look, lids, door: state.door, glow, night: 0, sleep: false, smile: state.smile });
        }

        const sway = 1 - smooth(gather);
        state.camX = damp(state.camX, (pointer.seen ? pointer.x / W - 0.5 : 0) * 0.5 * fly, 4, dt);
        state.camY = damp(state.camY, (pointer.seen ? 0.5 - pointer.y / H : 0) * 0.3 * fly, 4, dt);
        camera.position.set(state.camX * sway, state.camY * sway, camZ);

        sky.mesh.visible = true;
        sky.set(crossed, mix(1.35, 1, smooth(ramp(fly, 0, 0.62))), 1 - cy / H, 0.75 * (1 - ramp(p, 0.1, 0.4)));
        if (!crossed && frames % 4 === 0) sky.paintDay(now);

        const stencil = crossed ? T.AlwaysStencilFunc : T.EqualStencilFunc;
        drawWindows(now, { gather, landed, glow, stencil });
        dust.points.visible = state.door > 0.02;
        dust.lines.visible = dust.points.visible && state.speed > 0.02;
        dust.set(now, 1 - glow, clamp(state.speed * 9, 0, 3.2), stencil, ratio);

        stage(landed);
        const near = p < 0.13;
        put(el.knock, 'visibility', near ? 'visible' : 'hidden');
        if (near) {
            const w = Math.round((size * H) / 2);
            put(el.knock, 'width', `${w}px`);
            put(el.knock, 'height', `${w}px`);
            put(el.knock, 'transform', `translate3d(${Math.round(cx - w / 2)}px,${Math.round(cy - w / 2)}px,0)`);
        } else hover = false;

        renderer.render(scene, camera);
    }

    /* Only one full-screen sky is composited at a time: the live one, then the painted one. */
    function show(live) {
        put(canvas, 'visibility', live ? 'visible' : 'hidden');
        put(el.still, 'visibility', live && !host ? 'hidden' : 'visible');
    }

    function rest() {
        stage(1);
        show(false);
    }

    function frame(ms) {
        const now = ms / 1000;
        const goal = progress();
        const inJourney = scrollY < layout.journeyEnd + layout.vh;
        if (goal === 1) p = 1;
        const slot = inJourney ? null : slots.find((s) => s.near) || null;

        if (!inJourney && !slot) {
            rest();
            running = false;
            return;
        }
        raf = requestAnimationFrame(frame);
        const calm = now - scrollAt > 0.5 && now - pointer.at > 0.6 && now - hop > 1 && Math.abs(goal - p) < 0.001;
        if (calm && now - lastT < 0.03) return;
        frames += 1;

        const dt = clamp(now - lastT, 0.001, 0.05);
        lastT = now;
        introStart ??= goal < 0.02 ? now : -9;
        const t = now - Math.max(introStart, 0);

        if (slot) {
            if (host !== slot) moveTo(slot);
            show(true);
            drawSlot(now, t, dt);
            return;
        }

        p = damp(p, goal, 8, dt);
        if (Math.abs(goal - p) < 0.0004) p = goal;
        state.speed = damp(state.speed, Math.abs(p - lastP) / dt, 7, dt);
        lastP = p;
        if (p >= BEAT.rest && goal >= BEAT.rest) {
            rest();
            if (p === goal) {
                cancelAnimationFrame(raf);
                running = false;
            }
            return;
        }
        if (host) moveTo(null);
        show(true);
        drawJourney(now, t, dt);
    }

    function wake() {
        if (running) return;
        running = true;
        lastT = performance.now() / 1000;
        raf = requestAnimationFrame(frame);
    }

    addEventListener('scroll', () => {
        scrollAt = performance.now() / 1000;
        if (!running && scrollY < layout.journeyEnd + layout.vh * 1.5) wake();
    }, { passive: true });

    /* Compile everything before the first visible frame, so nothing hitches mid-scroll. */
    p = progress();
    lastP = p;
    camera.position.z = CAM_Z;
    face.warm();
    await Promise.all([renderer.compileAsync(scene, camera), document.fonts.ready]);
    resize();
    sky.paintDay(0);
    [T.EqualStencilFunc, T.AlwaysStencilFunc].forEach((stencil) => {
        reveal([sky.mesh, face.group, ...drifting], true);
        windows.forEach((w) => { w.mesh.material.stencilFunc = stencil; });
        dust.set(0, 1, 1, stencil, ratio);
        face.warm();
        renderer.render(scene, camera);
    });
    root.classList.add('is-lit');

    const nearby = new IntersectionObserver((entries) => {
        entries.forEach((e) => { slots.find((s) => s.node === e.target).near = e.isIntersecting; });
        wake();
    }, { rootMargin: '25% 0px' });
    slots.forEach((s) => nearby.observe(s.node));

    /* A phone's address bar changes the height a little on every scroll; that isn't a resize. */
    let width = innerWidth;
    let height = innerHeight;
    addEventListener('resize', () => {
        if (innerWidth === width && Math.abs(innerHeight - height) < 120) return;
        width = innerWidth;
        height = innerHeight;
        resize();
    });
}
