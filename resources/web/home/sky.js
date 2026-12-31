import * as T from './three.min.js?v=2';

const SKY_VERT = 'void main(){gl_Position=vec4(position.xy,1.,1.);}';
const SCREEN_VERT = 'void main(){gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}';

/* Painted into textures: the day small and often, the night once. */
const PAINT_FRAG = `
precision highp float;
uniform vec2 uRes;uniform float uTime,uNight,uAspect;
float hash(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
  return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float v=0.,a=.5;for(int i=0;i<4;i++){v+=a*noise(p);p=p*2.03+17.;a*=.5;}return v;}


vec3 daySky(vec2 uv,float asp){
  vec2 q=vec2(uv.x*asp,uv.y);
  float w=fbm(q*1.1+vec2(uTime*.012,uTime*.005));
  float t=uv.x*.40+(1.-uv.y)*.76+(w-.5)*.36;
  vec3 c=mix(vec3(.455,.745,.985),vec3(.69,.875,.992),smoothstep(0.,.34,t));
  c=mix(c,vec3(.986,.957,.89),smoothstep(.28,.60,t));
  c=mix(c,vec3(.994,.862,.68),smoothstep(.56,.84,t));
  c=mix(c,vec3(.968,.70,.62),smoothstep(.80,1.12,t));
  float cloud=smoothstep(.46,.84,fbm(q*vec2(1.2,2.7)+vec2(-uTime*.018,0.)+w));
  c=mix(c,vec3(1.,.988,.965),cloud*.6);
  return c;
}

vec3 nightSky(vec2 uv,float asp){
  vec2 p=vec2((uv.x-.5)*asp,uv.y-.5);
  vec2 z=p;
  vec3 c=mix(vec3(.026,.030,.078),vec3(.075,.086,.180),smoothstep(-.9,1.1,z.x));
  float lit=0.;
  for(int i=0;i<5;i++){
    float f=float(i);
    vec2 C;float R;vec3 tint;
    if(i==0){C=vec2(1.90,-1.55);R=1.50;tint=vec3(.215,.255,.430);}
    else if(i==1){C=vec2(1.55,-1.90);R=2.02;tint=vec3(.150,.170,.330);}
    else if(i==2){C=vec2(1.30,-2.30);R=2.72;tint=vec3(.205,.195,.360);}
    else if(i==3){C=vec2(1.15,-2.10);R=2.96;tint=vec3(.265,.235,.400);}
    else {C=vec2(1.60,-1.70);R=2.98;tint=vec3(.180,.165,.300);}
    C+=vec2(sin(f*1.7+2.4),cos(f*2.3+1.9))*(.10+.035*f);
    R+=sin(f*1.1+2.2)*.12;
    vec2 v=z-C;
    float d=length(v)-R;
    vec3 sheet=mix(vec3(.030,.031,.075),tint,exp(-max(d,0.)*3.4));
    float cover=smoothstep(0.,.0022,d);
    c=mix(c,sheet,cover);
    lit=mix(lit,exp(-max(d,0.)*3.4),cover);
    float along=noise(vec2(atan(v.y,v.x)*5.+f*9.  ,f));
    c+=vec3(.52,.56,.98)*(exp(-abs(d)*430.)*.85+exp(-abs(d)*34.)*.10)*(.12+.88*along);
  }
  vec2 g=p*34.;
  vec2 id=floor(g);float h=hash(id);
  if(h>.90){
    vec2 o=vec2(hash(id+3.1),hash(id+7.7))*.7+.15;
    float r=length(fract(g)-o);
    float tw=.55+.45*sin(h*600.);
    c+=vec3(.86,.89,1.)*smoothstep(.055,.0,r)*tw*(1.-lit)*(h-.88)*8.;
  }
  return c;
}

void main(){
  vec2 uv=gl_FragCoord.xy/uRes;
  vec3 c=uNight>.5?nightSky(uv,uAspect):daySky(uv,uAspect);
  gl_FragColor=vec4(c+(hash(gl_FragCoord.xy)-.5)/160.*uNight,1.);
}`;

const SKY_FRAG = `
precision highp float;
uniform sampler2D uTex;uniform vec2 uRes;uniform vec3 uSun;uniform float uZoom,uGlow,uDither;
void main(){
  vec2 uv=gl_FragCoord.xy/uRes;
  vec3 c=texture2D(uTex,(uv-.5)*uZoom+.5).rgb;
  vec2 s=vec2((uv.x-uSun.x)*uRes.x/uRes.y,uv.y-uSun.y);
  c=mix(c,vec3(1.,.985,.94),uSun.z*exp(-dot(s,s)*5.));
  c=mix(c,vec3(.965,.968,1.),uGlow);
  c+=(fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))))-.5)*uDither;
  gl_FragColor=vec4(c,1.);
}`;

export function buildSky(renderer, camera) {
    const paint = new T.ShaderMaterial({
        vertexShader: SKY_VERT,
        fragmentShader: PAINT_FRAG,
        uniforms: { uRes: { value: new T.Vector2() }, uTime: { value: 0 }, uNight: { value: 0 }, uAspect: { value: 1 } },
        depthTest: false,
        depthWrite: false,
    });
    const quad = (material) => {
        const mesh = new T.Mesh(new T.PlaneGeometry(2, 2), material);
        mesh.frustumCulled = false;
        return mesh;
    };
    const easel = new T.Scene();
    easel.add(quad(paint));

    const canvas = (type) => new T.WebGLRenderTarget(4, 4, { type, depthBuffer: false, minFilter: T.LinearFilter, magFilter: T.LinearFilter, generateMipmaps: false });
    const day = canvas(T.HalfFloatType);
    const night = canvas(T.UnsignedByteType);
    day.setSize(384, 240);
    const paintInto = (target, isNight, time) => {
        paint.uniforms.uRes.value.set(target.width, target.height);
        paint.uniforms.uNight.value = isNight;
        paint.uniforms.uTime.value = time;
        paint.uniforms.uAspect.value = camera.aspect;
        renderer.setRenderTarget(target);
        renderer.render(easel, camera);
        renderer.setRenderTarget(null);
    };

    const res = { value: new T.Vector2() };
    const zoom = { value: 1 };
    const backdrop = new T.ShaderMaterial({
        vertexShader: SKY_VERT,
        fragmentShader: SKY_FRAG,
        uniforms: { uTex: { value: day.texture }, uRes: res, uSun: { value: new T.Vector3(0.5, 0.2, 0.5) }, uZoom: { value: 1 }, uGlow: { value: 0 }, uDither: { value: 1 / 200 } },
        depthTest: false,
        depthWrite: false,
    });
    const mesh = quad(backdrop);
    mesh.renderOrder = -10;

    /* What shows through the open door: the same night, held in place on screen. */
    const portal = new T.ShaderMaterial({
        vertexShader: SCREEN_VERT,
        fragmentShader: SKY_FRAG,
        uniforms: { uTex: { value: night.texture }, uRes: res, uSun: { value: new T.Vector3() }, uZoom: zoom, uGlow: { value: 0 }, uDither: { value: 0 } },
        depthWrite: false,
        transparent: true,
        stencilWrite: true,
        stencilRef: 1,
        stencilZPass: T.ReplaceStencilOp,
    });

    return {
        mesh,
        portal,
        res: res.value,
        paintDay: (time) => paintInto(day, 0, time),
        paintNight() {
            night.setSize(res.value.x, res.value.y);
            paintInto(night, 1, 0);
        },
        set(inside, magnify, sunY, sunPower) {
            const u = backdrop.uniforms;
            zoom.value = magnify;
            u.uTex.value = inside ? night.texture : day.texture;
            u.uZoom.value = inside ? magnify : 1;
            u.uDither.value = inside ? 0 : 1 / 200;
            u.uSun.value.set(0.5, sunY, inside ? 0 : sunPower);
        },
    };
}
