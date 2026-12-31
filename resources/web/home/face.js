import * as T from './three.min.js?v=2';
import { mix } from './util.js?v=2';

/* The app icon, modelled from its 1024 px artwork: a frame, and a door with a face. */
export function buildFace(portalMat) {
    const group = new T.Group();
    const tilt = new T.Group();
    group.add(tilt);

    const palettes = {
        frame: [
            ['9AD6FB', '7CC4F8', 'C4DFE2', 'FBE0A6', '7CC8FA', 'AAD8F0', 'F6E6C6', 'F8CC9C', 'AED8E6', 'F4E2BE', 'F8CDAE', 'F3AF9E', 'F8DEA4', 'F6CA9E', 'F2B4A2', 'F3B2A6'],
            ['3A3D55', '35384E', '2A2D40', '1D2030', '32354A', '25283A', '1E2130', '171925', '1E202E', '191B28', '141620', '10121B', '141622', '11131D', '0F111A', '10121A'],
        ],
        door: [
            ['EAF6FD', 'F2F8F9', 'FAF6EC', 'FCF1DD', 'F0F7F8', 'F9F5EA', 'FCF2E2', 'FCECDB', 'F9F3E4', 'FCF1E0', 'FCEBDA', 'FAE4D6', 'FBEEDA', 'FCEAD7', 'FAE4D4', 'F7DBCE'],
            ['4C5069', '4A4D64', '3C3F54', '2E3144', '40435A', '383B4F', '303346', '282A3B', '2F3144', '2A2D3E', '262837', '212330', '232534', '20222F', '1E202C', '1D1F2A'],
        ],
    };
    const bytes = (hexes) => hexes.map((h) => [0, 2, 4].map((i) => parseInt(h.slice(i, i + 2), 16)));
    const gradient = (pair) => {
        const [lit, dark] = pair.map(bytes);
        const data = new Uint8Array(64);
        const tex = new T.DataTexture(data, 4, 4, T.RGBAFormat);
        tex.colorSpace = T.SRGBColorSpace;
        tex.magFilter = tex.minFilter = T.LinearFilter;
        let last = -1;
        return {
            tex,
            set(night) {
                if (night === last) return;
                last = night;
                for (let row = 0; row < 4; row++) {
                    for (let col = 0; col < 4; col++) {
                        const src = (3 - row) * 4 + col;
                        const out = (row * 4 + col) * 4;
                        for (let c = 0; c < 3; c++) data[out + c] = mix(lit[src][c], dark[src][c], night);
                        data[out + 3] = 255;
                    }
                }
                tex.needsUpdate = true;
            },
        };
    };
    const maps = { frame: gradient(palettes.frame), door: gradient(palettes.door) };
    maps.frame.set(0);
    maps.door.set(0);

    const squircle = (half, n) => {
        const pts = [];
        for (let i = 0; i < 144; i++) {
            const a = (i / 144) * Math.PI * 2;
            const c = Math.cos(a);
            const s = Math.sin(a);
            const r = (Math.abs(c) ** n + Math.abs(s) ** n) ** (-1 / n);
            pts.push(new T.Vector2(c * r * half, s * r * half));
        }
        return pts;
    };
    const rounded = (half, r) => {
        const s = new T.Shape();
        const k = half - r;
        s.moveTo(-k, -half);
        s.lineTo(k, -half);
        s.absarc(k, -k, r, -Math.PI / 2, 0);
        s.lineTo(half, k);
        s.absarc(k, k, r, 0, Math.PI / 2);
        s.lineTo(-k, half);
        s.absarc(-k, k, r, Math.PI / 2, Math.PI);
        s.lineTo(-half, -k);
        s.absarc(-k, -k, r, Math.PI, Math.PI * 1.5);
        return s;
    };
    const solid = (shape, depth, bevel, span) => {
        let g = new T.ExtrudeGeometry(shape, {
            depth, bevelEnabled: true, bevelThickness: bevel, bevelSize: bevel, bevelOffset: -bevel, bevelSegments: 8, curveSegments: 28,
        });
        g = T.toCreasedNormals(g, 0.7);
        const pos = g.attributes.position;
        const uv = g.attributes.uv;
        for (let i = 0; i < pos.count; i++) uv.setXY(i, pos.getX(i) / (2 * span) + 0.5, pos.getY(i) / (2 * span) + 0.5);
        return g;
    };

    const HOLE = 0.708;
    const outer = new T.Shape(squircle(1, 5));
    outer.holes.push(new T.Path(rounded(HOLE, 0.33).getPoints(28)));
    const frameMat = new T.MeshStandardMaterial({ map: maps.frame.tex, roughness: 0.3 });
    const frame = new T.Mesh(solid(outer, 0.2, 0.055, 1), frameMat);
    frame.position.z = -0.17;
    frame.castShadow = frame.receiveShadow = true;
    tilt.add(frame);

    const portal = new T.Mesh(new T.ShapeGeometry(rounded(HOLE + 0.03, 0.34), 28), portalMat);
    portal.position.z = -0.1;
    portal.renderOrder = 1;
    tilt.add(portal);

    const HALF_DOOR = 0.688;
    const hinge = new T.Group();
    hinge.position.set(-HALF_DOOR, 0, 0.035);
    const door = new T.Group();
    door.position.x = HALF_DOOR;
    hinge.add(door);
    tilt.add(hinge);

    const doorMat = new T.MeshStandardMaterial({ map: maps.door.tex, roughness: 0.38 });
    const slab = new T.Mesh(solid(rounded(HALF_DOOR, 0.312), 0.05, 0.03, HALF_DOOR), doorMat);
    slab.position.z = -0.08;
    slab.castShadow = slab.receiveShadow = true;
    door.add(slab);

    const FRONT = 0.032;
    const at = (x, y) => [(x - 512) / 512, (512 - y) / 512];
    [['#F0353F', 281], ['#F6B921', 393], ['#36B942', 505]].forEach(([color, x]) => {
        const m = new T.Mesh(new T.SphereGeometry(0.08, 40, 24), new T.MeshPhysicalMaterial({
            color, roughness: 0.24, clearcoat: 1, clearcoatRoughness: 0.08,
        }));
        const [mx, my] = at(x, 287);
        m.position.set(mx, my, FRONT - 0.004);
        m.scale.z = 0.42;
        m.castShadow = true;
        door.add(m);
    });

    const ink = new T.MeshPhysicalMaterial({ color: '#141210', roughness: 0.26, clearcoat: 1, clearcoatRoughness: 0.12 });
    const inkDay = new T.Color('#141210');
    const inkNight = new T.Color('#F4F4F8');
    const stroke = (curve, segments = 48) => {
        const g = new T.Group();
        const tube = new T.Mesh(new T.TubeGeometry(curve, segments, 0.037, 18, false), ink);
        tube.castShadow = true;
        g.add(tube);
        [0, 1].forEach((u) => {
            const cap = new T.Mesh(new T.SphereGeometry(0.037, 18, 14), ink);
            cap.position.copy(curve.getPoint(u));
            cap.castShadow = true;
            g.add(cap);
        });
        g.position.z = FRONT + 0.004;
        g.scale.z = 0.8;
        door.add(g);
        return g;
    };
    const vec = (x, y) => new T.Vector3(...at(x, y), 0);

    const eyes = [354, 660].map((x) => {
        const eye = new T.Mesh(new T.CapsuleGeometry(0.037, 0.1, 10, 20), ink);
        const [ex, ey] = at(x, 443);
        eye.userData = { x: ex, y: ey };
        eye.castShadow = true;
        door.add(eye);
        const lid = stroke(new T.CatmullRomCurve3([vec(-34, 0), vec(0, 20), vec(34, 0)].map((q) => new T.Vector3((q.x + 1) * 1.05, q.y - 1, 0))), 20);
        lid.position.x = ex;
        lid.position.y = ey;
        lid.visible = false;
        return { eye, lid };
    });

    const nosePath = new T.CurvePath();
    nosePath.add(new T.LineCurve3(vec(528, 418), vec(528, 530)));
    nosePath.add(new T.CubicBezierCurve3(vec(528, 530), vec(528, 566), vec(510, 589), vec(478, 590)));
    const nose = stroke(nosePath);
    const smile = stroke(new T.CatmullRomCurve3([vec(384, 673), vec(436, 706), vec(505, 720), vec(574, 706), vec(625, 673)]));
    const smileY = at(505, 690)[1];
    smile.children.forEach((c) => { c.position.y -= smileY; });

    const glowMat = new T.ShaderMaterial({
        vertexShader: 'varying vec2 vP;void main(){vP=position.xy;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
        fragmentShader: `varying vec2 vP;uniform float uK;
          void main(){vec2 q=abs(vP)-vec2(.38);float d=length(max(q,0.))-.33;
          float side=smoothstep(-.75,.75,vP.x);
          float a=exp(-max(d,0.)*mix(9.,2.8,side))*smoothstep(-.10,.02,d)*(.12+.88*side)*uK;gl_FragColor=vec4(vec3(.96,.97,1.),a*.9);}`,
        uniforms: { uK: { value: 0 } },
        transparent: true,
        depthWrite: false,
        depthTest: false,
    });
    const halo = new T.Mesh(new T.PlaneGeometry(4.6, 4.6), glowMat);
    halo.position.z = 0.3;
    halo.renderOrder = 6;
    tilt.add(halo);
    const lamp = new T.PointLight('#D9E2FF', 0, 4, 1.6);
    lamp.position.set(0.3, 0, 0.02);
    tilt.add(lamp);

    return {
        group,
        warm() {
            halo.visible = true;
            eyes.forEach(({ lid }) => { lid.visible = true; });
        },
        pose({ look, lids, door: open, glow, night, sleep, smile: joy }) {
            maps.frame.set(night);
            maps.door.set(night);
            frameMat.envMapIntensity = doorMat.envMapIntensity = mix(0.78, 0.6, night);
            ink.color.lerpColors(inkDay, inkNight, night);

            tilt.rotation.set(-look.y * 0.2, look.x * 0.3, -look.x * 0.025);
            hinge.rotation.y = -open * 2.25;

            eyes.forEach(({ eye, lid }) => {
                eye.position.set(eye.userData.x + look.x * 0.045, eye.userData.y + look.y * 0.04, FRONT + 0.006);
                eye.scale.set(1, sleep ? 0.001 : Math.max(lids * (1 - joy * 0.06), 0.13), 0.8);
                eye.visible = !sleep;
                lid.visible = Boolean(sleep);
            });
            nose.position.x = look.x * 0.022;
            nose.position.y = look.y * 0.02;
            smile.position.x = look.x * 0.014;
            smile.position.y = smileY + look.y * 0.012;
            smile.scale.set(sleep ? 0.8 : 1 + joy * 0.13, sleep ? 0.75 : 1 + joy * 0.5, 0.8);

            portal.material.uniforms.uGlow.value = glow;
            glowMat.uniforms.uK.value = glow;
            halo.visible = glow > 0.002;
            lamp.intensity = glow * 7;
        },
    };
}
