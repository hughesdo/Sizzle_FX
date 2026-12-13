// Speaker Quake: masked speakers swell, rattle and churn on the drive; light + shock rings in the air around them.
uniform float swell;
uniform float rattle;
uniform float turbulence;
uniform float turbScale;
uniform float air;
uniform float reach;
uniform float rings;
uniform float ringWarp;
uniform int   ringCount;
uniform float rimGlow;
uniform vec3  colorA;
uniform vec3  colorB;
uniform float idle;

float h21(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p){ float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++){ s += a * vnoise(p); p = p * 2.03 + 17.1; a *= 0.5; } return s; }
vec2 warp2(vec2 p, float t){ return vec2(fbm(p + vec2(0.0, t)), fbm(p + vec2(5.2, -t * 1.3) + 3.1)) - 0.5; }

// golden-spiral blur of the mask, radius R in uv (x already aspect-scaled by caller)
float blurMask(vec2 uv, vec2 R, int n){
  float s = 0.0;
  for (int i = 0; i < 48; i++){
    if (i >= n) break;
    float fi = float(i) + 0.5, d = sqrt(fi / float(n)), a = fi * 2.39996;
    s += maskAt(clamp(uv + vec2(cos(a), sin(a)) * d * R, 0.0, 1.0));
  }
  return s / float(n);
}

float luma(vec3 c){ return dot(c, vec3(0.299, 0.587, 0.114)); }

void mainImage(out vec4 fragColor, in vec2 fragCoord){
  vec2 uv = fragCoord / iResolution.xy;
  float S = iResolution.y / 1080.0;
  vec2 px = 1.0 / iResolution.xy;
  float k = clamp(idle + (1.0 - idle) * uAudio, 0.0, 1.5);        // drive with an idle floor
  float t = uFlow * 0.9 + iTime * 0.3;

  // --- mask fields
  float m = maskAt(uv);
  vec2 Rs = 16.0 * S * px;                                         // small blur: swell gradient
  float e = 7.0 * S;
  float bx1 = blurMask(uv + vec2(e, 0) * px, Rs, 16), bx0 = blurMask(uv - vec2(e, 0) * px, Rs, 16);
  float by1 = blurMask(uv + vec2(0, e) * px, Rs, 16), by0 = blurMask(uv - vec2(0, e) * px, Rs, 16);
  vec2 gS = vec2(bx1 - bx0, by1 - by0);                             // points into the speaker
  vec2 Rw = reach * S * px;                                         // wide blur: the air zone
  float B  = blurMask(uv, Rw, 40);
  float Bx = blurMask(uv + vec2(24.0 * S, 0) * px, Rw, 40);
  float By = blurMask(uv + vec2(0, 24.0 * S) * px, Rw, 40);
  vec2 gW = vec2(Bx - B, By - B);
  vec2 dirOut = -gW / max(length(gW), 1e-5);                        // away from the speakers
  float inside = smoothstep(0.35, 0.8, m);
  float airZone = clamp(B * 2.2, 0.0, 1.0) * (1.0 - inside);

  // --- displacement (in px @ output res)
  vec2 d = vec2(0.0);
  d += gS * swell * S * k * 1.6;                                    // sample from inside => edges push out
  float rt = floor(iTime * 48.0);
  vec2 jit = vec2(h21(vec2(rt, 1.3)), h21(vec2(rt, 7.9))) - 0.5;
  d += jit * rattle * S * k * 2.0 * max(inside, clamp(length(gS) * 4.0, 0.0, 1.0));
  vec2 p = uv * vec2(iResolution.x / iResolution.y, 1.0) * turbScale;
  d += warp2(p, t * 1.7) * turbulence * S * (0.25 + k) * 2.0 * inside;   // cones churn
  d += warp2(p * 0.6 + 9.0, t * 2.3) * air * S * (0.2 + k) * 2.0 * airZone; // air shimmer

  // --- shockwave rings: contours of the wide blur travel outward each beat
  float dist = 1.0 - clamp(B / 0.5, 0.0, 1.0);                      // 0 at the speaker edge, 1 at reach
  float ringL = 0.0;
  int rc = ringCount;
  for (int i = 0; i < 4; i++){
    if (i >= rc) break;
    float ph = fract(uBeat + float(i) / float(rc));
    float pos = ph;                                                 // ring travels 0 -> 1 over its life
    float w = 0.035 + 0.05 * pos;
    float z = (dist - pos) / w; float band = exp(-z * z);
    float life = (1.0 - ph) * (1.0 - ph);
    ringL += band * life;
  }
  ringL *= (1.0 - inside) * step(0.002, B) * k;
  d += dirOut * ringL * ringWarp * S;

  vec3 col = texture(iChannel0, clamp(uv - d * px, 0.0, 1.0)).rgb;

  // --- rim light inside the speakers (cone edges flare on hits)
  vec2 su = clamp(uv - d * px, 0.0, 1.0);
  float l1 = luma(texture(iChannel0, su + vec2(px.x * 1.5 * S, 0)).rgb), l2 = luma(texture(iChannel0, su - vec2(px.x * 1.5 * S, 0)).rgb);
  float l3 = luma(texture(iChannel0, su + vec2(0, px.y * 1.5 * S)).rgb), l4 = luma(texture(iChannel0, su - vec2(0, px.y * 1.5 * S)).rgb);
  float edge = clamp(length(vec2(l1 - l2, l3 - l4)) * 4.0, 0.0, 1.0);
  float hue = 0.5 + 0.5 * sin(uv.y * 9.0 + t * 1.5 + uBarPh * 6.2832);
  vec3 tint = mix(colorA, colorB, hue);
  col += tint * edge * rimGlow * k * inside * 0.9;
  col += tint * rimGlow * 0.12 * k * k * inside;                    // the whole cone breathes a little light

  // --- light on the shock rings (additive, fades with distance)
  vec3 ringTint = mix(colorB, colorA, dist);
  col += ringTint * ringL * rings * (1.0 - dist * 0.6) * 0.6;

  fragColor = vec4(col, 1.0);
}
