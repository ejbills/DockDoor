import * as T from './three.min.js?v=2';

const WINDOW_FRAG = `
precision highp float;
uniform sampler2D uTex;uniform vec4 uCell;uniform vec2 uSize;uniform float uAlpha,uDim,uFx,uRadius;
varying vec2 vP;
float box(vec2 p,vec2 b,float r){vec2 q=abs(p)-b+r;return length(max(q,0.))+min(max(q.x,q.y),0.)-r;}
void main(){
  vec2 b=uSize*.5;
  float d=box(vP,b,uRadius);
  float aa=max(fwidth(d),1e-4);
  float a=1.-smoothstep(-aa,aa*.2,d);
  vec2 t=clamp(vP/uSize+.5,.003,.997);
  vec3 c=texture2D(uTex,uCell.xy+t*uCell.zw).rgb;
  c=mix(vec3(.149,.141,.243),c,uDim);
  float rim=smoothstep(-.016,-.002,d)*(.30+.70*smoothstep(-.5,.5,dot(normalize(vP+1e-4),vec2(-.5,.85))));
  c=mix(c,vec3(.80,.84,1.),rim*.75*uFx);
  float sh=exp(-max(d,0.)*9.)*.42*uFx*(1.-a);
  float al=a+sh;
  gl_FragColor=vec4(c*a/max(al,1e-4),al*uAlpha);
}`;

/* Six real window captures. The first four end up on the thumbnails in previews-poster.webp. */
export async function buildWindows() {
    const tex = await new T.TextureLoader().loadAsync('/resources/web/home/windows.webp');
    tex.minFilter = T.LinearMipmapLinearFilter;
    tex.anisotropy = 8;
    const layout = [
        { cell: 0, home: 0, aspect: 1.572, x: -0.66, y: 0.5, d: 7, w: 0.31, r: [0.1, 0.5, 0.05], delay: 0 },
        { cell: 1, home: 1, aspect: 1.572, x: 0.6, y: 0.56, d: 6, w: 0.3, r: [0.12, -0.46, -0.05], delay: 0.08 },
        { cell: 2, home: 2, aspect: 1.572, x: -0.56, y: -0.52, d: 5.4, w: 0.32, r: [-0.14, 0.38, -0.04], delay: 0.16 },
        { cell: 3, home: 3, aspect: 1.572, x: 0.64, y: -0.46, d: 6.6, w: 0.3, r: [-0.1, -0.42, 0.06], delay: 0.24 },
        { cell: 4, home: -1, aspect: 1.503, x: -0.04, y: 0.86, d: 10, w: 0.25, r: [0.3, 0.08, 0.03], delay: 0 },
        { cell: 5, home: -1, aspect: 1.836, x: 0.05, y: -0.88, d: 9, w: 0.27, r: [-0.32, -0.1, -0.03], delay: 0 },
    ];
    return layout.map((w) => {
        const h = 1 / w.aspect;
        const uniforms = {
            uTex: { value: tex },
            uCell: { value: [(w.cell % 3) / 3, w.cell < 3 ? 0.5 : 0, 1 / 3, 0.5] },
            uSize: { value: new T.Vector2(1, h) },
            uAlpha: { value: 1 },
            uDim: { value: 1 },
            uFx: { value: 1 },
            uRadius: { value: w.home >= 0 ? 0.052 : 0.036 },
        };
        const mesh = new T.Mesh(new T.PlaneGeometry(1.5, h + 0.5), new T.ShaderMaterial({
            vertexShader: 'varying vec2 vP;void main(){vP=position.xy;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
            fragmentShader: WINDOW_FRAG,
            uniforms,
            transparent: true,
            depthWrite: false,
            stencilWrite: true,
            stencilRef: 1,
            stencilFunc: T.EqualStencilFunc,
        }));
        mesh.renderOrder = 3;
        mesh.visible = false;
        return { ...w, mesh, uniforms };
    });
}

export function buildDust() {
    const N = 340;
    const pts = new Float32Array(N * 3);
    const seg = new Float32Array(N * 6);
    const end = new Float32Array(N * 2);
    const seed = new Float32Array(N);
    const seed2 = new Float32Array(N * 2);
    for (let i = 0; i < N; i++) {
        const a = Math.random() * Math.PI * 2;
        const r = 0.35 + Math.random() ** 0.7 * 5.5;
        const xyz = [Math.cos(a) * r, Math.sin(a) * r * 0.75, 1 - Math.random() * 19];
        pts.set(xyz, i * 3);
        seg.set(xyz, i * 6);
        seg.set(xyz, i * 6 + 3);
        end[i * 2 + 1] = 1;
        seed[i] = seed2[i * 2] = seed2[i * 2 + 1] = Math.random();
    }
    const u = { uTime: { value: 0 }, uAlpha: { value: 1 }, uTrail: { value: 0 }, uPx: { value: 1 } };
    const common = { uniforms: u, transparent: true, depthWrite: false, blending: T.AdditiveBlending, stencilWrite: true, stencilRef: 1, stencilFunc: T.EqualStencilFunc };

    const pg = new T.BufferGeometry();
    pg.setAttribute('position', new T.BufferAttribute(pts, 3));
    pg.setAttribute('aSeed', new T.BufferAttribute(seed, 1));
    const points = new T.Points(pg, new T.ShaderMaterial({
        ...common,
        vertexShader: `attribute float aSeed;uniform float uTime,uPx;varying float vA;
          void main(){vec3 q=position;q.x+=sin(uTime*.16+aSeed*40.)*.12;q.y+=sin(uTime*.13+aSeed*70.)*.14;
          vec4 m=modelViewMatrix*vec4(q,1.);gl_Position=projectionMatrix*m;
          float z=-m.z;gl_PointSize=min(uPx*(9.+16.*aSeed)/max(z,.6),uPx*9.);
          vA=(.35+.65*sin(uTime*(.5+aSeed)+aSeed*50.)*.5+.32)*smoothstep(.3,1.6,z)*smoothstep(20.,10.,z);}`,
        fragmentShader: `uniform float uAlpha;varying float vA;
          void main(){float r=length(gl_PointCoord-.5);gl_FragColor=vec4(.74,.78,1.,smoothstep(.5,.05,r)*vA*uAlpha*.7);}`,
    }));
    const lg = new T.BufferGeometry();
    lg.setAttribute('position', new T.BufferAttribute(seg, 3));
    lg.setAttribute('aEnd', new T.BufferAttribute(end, 1));
    lg.setAttribute('aSeed', new T.BufferAttribute(seed2, 1));
    const lines = new T.LineSegments(lg, new T.ShaderMaterial({
        ...common,
        vertexShader: `attribute float aEnd,aSeed;uniform float uTrail;varying float vA;
          void main(){vec3 q=position;q.z-=aEnd*uTrail*(.35+aSeed);vec4 m=modelViewMatrix*vec4(q,1.);
          gl_Position=projectionMatrix*m;vA=(1.-aEnd)*smoothstep(0.,.8,uTrail)*smoothstep(20.,6.,-m.z);}`,
        fragmentShader: 'varying float vA;void main(){gl_FragColor=vec4(.70,.74,1.,vA*.6);}',
    }));
    points.frustumCulled = lines.frustumCulled = false;
    points.renderOrder = 2;
    lines.renderOrder = 2;
    return {
        points,
        lines,
        set(time, alpha, trail, stencil, px) {
            u.uTime.value = time;
            u.uAlpha.value = alpha;
            u.uTrail.value = trail;
            u.uPx.value = px;
            points.material.stencilFunc = lines.material.stencilFunc = stencil;
        },
    };
}
