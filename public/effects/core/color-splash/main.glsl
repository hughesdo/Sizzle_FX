// Color Splash / Image pass. iChannel0 = chain input, iChannel1 = State (this frame, row 0 = the splats).
// One splat = a lumpy paint core, thin tendrils that taper and end in a round drop (smooth-unioned like
// liquid), droplets flung outward, drips that run down, a thin shock ring on the hit. It bursts out on the
// hit, breathes with the audio drive, then breaks up into specks and fades.
// Blend "paint": the splat colour takes the picture's own light and shading underneath (so it stays vivid on
// bright walls and the surface still shows through), plus a soft glow around it. "screen"/"add": pure light.
uniform vec3  colorA;
uniform vec3  colorB;
uniform vec3  colorC;
uniform float size;
uniform float life;
uniform float intensity;
uniform float opacity;
uniform float spikes;
uniform float droplets;
uniform float drips;
uniform float rim;
uniform float glow;
uniform float ring;
uniform float centerAvoid;
uniform float audioPush;
uniform int   blend;

#define SLOTS 8
#define TAU 6.2831853

float hs(float s, float k){
  uint x = uint(s) * 747796405u + uint(k) * 2891336453u + 12345u;
  x ^= x >> 16; x *= 2246822519u; x ^= x >> 13; x *= 3266489917u; x ^= x >> 16;
  return float(x) * (1.0 / 4294967295.0);
}
float h12(vec2 p){ vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float vnoise(vec2 p){
  vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
  return mix(mix(h12(i), h12(i + vec2(1, 0)), u.x), mix(h12(i + vec2(0, 1)), h12(i + vec2(1, 1)), u.x), u.y);
}
float smin(float a, float b, float k){ float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
vec3 pal(float r){ return r < 0.3333 ? colorA : (r < 0.6667 ? colorB : colorC); }
float luma(vec3 c){ return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
// distance to a tapered capsule from o along dir (unit), length L, radius w0 -> w1
float sdTaper(vec2 p, vec2 dir, float L, float w0, float w1){
  float h = clamp(dot(p, dir) / max(L, 1e-5), 0.0, 1.0);
  return length(p - dir * L * h) - mix(w0, w1, h);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord){
  vec2 uv = fragCoord / iResolution.xy;
  vec3 base = texture(iChannel0, uv).rgb;
  float asp = iResolution.x / iResolution.y;
  vec2 q = (uv - 0.5) * vec2(asp, 1.0);
  float px = 1.0 / iResolution.y;
  float pulse = 1.0 + audioPush * uAudio;
  float L0 = luma(base);

  vec3 col = base;
  vec3 light = vec3(0.0);

  for (int i = 1; i <= SLOTS; i++) {
    vec4 s = texelFetch(iChannel1, ivec2(i, 0), 0);
    if (s.w < 0.5 || s.x > life) continue;
    float age = s.x, seed = s.y + floor(uSeed) * 17.0;
    float str = clamp(s.z, 0.4, 1.2);

    float a = hs(seed, 1.0) * TAU;
    float rr = mix(centerAvoid * 0.8, 1.0, sqrt(hs(seed, 2.0)));
    vec2 c = vec2(cos(a) * 0.5 * asp * 0.9, sin(a) * 0.45) * rr;
    float R = size * (0.7 + 0.6 * hs(seed, 3.0)) * (0.8 + 0.3 * str);
    vec2 d = q - c;
    float dl = length(d);
    if (dl > R * 3.2) continue;

    float tl = age / life;
    float burst = 1.0 - exp(-age * 18.0);                    // core + tendrils shoot out on the hit
    float pop = (1.0 + 0.12 * exp(-age * 6.0) * sin(age * 40.0)) * (1.0 + 0.1 * audioPush * uAudio); // wobble as it lands, breathes with the drive
    float fly = 1.0 - exp(-age * 7.0);
    float aa = 1.2 * px + R * 0.01;

    // lumpy core
    float ang = atan(d.y, d.x);
    float lump = 0.08 * sin(ang * 3.0 + seed) + 0.06 * sin(ang * 5.0 + seed * 1.7) + 0.045 * sin(ang * 9.0 + seed * 2.9)
               + 0.03 * sin(ang * 15.0 + seed * 4.1);
    float rc = R * burst * pop * (0.7 + lump);
    float sd = dl - rc;

    // tendrils with a drop at the tip
    float nt = spikes;
    for (int k = 0; k < 12; k++) {
      if (float(k) >= nt) break;
      float ak = hs(seed, 10.0 + float(k)) * TAU;
      vec2 dir = vec2(cos(ak), sin(ak));
      float L = R * (0.45 + 0.75 * hs(seed, 30.0 + float(k))) * burst * pop;
      float w0 = R * (0.09 + 0.07 * hs(seed, 40.0 + float(k)));
      float w1 = R * (0.025 + 0.02 * hs(seed, 45.0 + float(k)));
      sd = smin(sd, sdTaper(d, dir, L, w0, w1), R * 0.06);
      float rd = R * (0.05 + 0.05 * hs(seed, 47.0 + float(k)));
      sd = smin(sd, length(d - dir * (L + rd * 0.6)) - rd * burst, R * 0.03);
    }
    // drips running down from the core
    for (int m = 0; m < 4; m++) {
      if (float(m) >= drips) break;
      float x0 = (hs(seed, 110.0 + float(m)) - 0.5) * 0.9 * R;
      float y0 = -R * 0.3;
      float L = R * (0.4 + 1.0 * hs(seed, 130.0 + float(m))) * smoothstep(0.08, 0.85, tl);
      float w = R * (0.035 + 0.025 * hs(seed, 140.0 + float(m)));
      vec2 dd = d - vec2(x0, y0);
      sd = smin(sd, sdTaper(dd, vec2(0.0, -1.0), L, w, w * 0.8), R * 0.05);
      sd = min(sd, length(dd - vec2(0.0, -L)) - w * 1.35);
    }
    float body = 1.0 - smoothstep(-aa, aa, sd);

    // droplets flung outward (separate specks)
    float drops = 0.0;
    for (int m = 0; m < 16; m++) {
      if (float(m) >= droplets * 16.0) break;
      float am = hs(seed, 50.0 + float(m)) * TAU;
      float dist = R * (1.0 + 1.5 * hs(seed, 70.0 + float(m))) * fly;
      float rad = R * (0.015 + 0.045 * hs(seed, 90.0 + float(m)));
      drops = max(drops, 1.0 - smoothstep(rad - aa, rad + aa, length(d - vec2(cos(am), sin(am)) * dist)));
    }

    // paint breaks up into specks over the second half of its life, then is gone
    float nz = vnoise(d / R * 7.0 + seed * 0.37) * 0.65 + vnoise(d / R * 19.0 + seed) * 0.35;
    float th = smoothstep(0.55, 1.0, tl);
    float keep = smoothstep(th - 0.06, th + 0.06, nz) * (1.0 - smoothstep(0.92, 1.0, tl));
    float cover = max(body, drops) * keep;

    // colour: two tones from the centre out, mottled like wet paint
    vec3 c1 = pal(hs(seed, 4.0)), c2 = pal(hs(seed, 5.0));
    float rad01 = clamp(dl / (R * 1.4), 0.0, 1.0);
    vec3 pc = mix(c1, c2, smoothstep(0.25, 0.95, rad01));
    float mott = 0.85 + 0.3 * (vnoise(d / R * 4.0 + seed * 0.11) - 0.5);
    float edge = body * (1.0 - smoothstep(0.0, R * 0.12, -sd));   // thin wet rim
    float flash = 1.0 + 0.8 * exp(-age * 9.0);

    if (blend == 0) {
      // paint: take the surface's own light, keep a bit of its colour so it looks ON the surface
      vec3 lit = pc * (0.3 + 0.95 * L0) * mott * (1.0 + rim * 0.6 * edge) * flash;
      lit = mix(lit, lit * (0.8 + 0.4 * base / max(L0, 0.05)), 0.15);
      col = mix(col, lit, clamp(cover * opacity * str * intensity, 0.0, 1.0));
    } else {
      light += pc * cover * (0.6 + rim * edge) * flash * str * intensity;
    }
    // soft glow around the splat + the shock ring: pure light, breathing with the audio
    float halo = exp(-max(sd, 0.0) / (R * 0.18)) * (1.0 - body) * keep;
    float rr2 = R * (0.5 + 2.2 * (1.0 - exp(-age * 5.0)));
    float rg = ring * exp(-age * 3.5) * (1.0 - smoothstep(R * 0.02, R * 0.02 + 2.0 * aa, abs(dl - rr2)));
    light += pc * (glow * 0.45 * halo + rg) * (1.0 - tl) * flash * str * intensity;
  }

  light *= pulse;
  vec3 outc = blend == 2 ? col + light : 1.0 - (1.0 - col) * (1.0 - clamp(light, 0.0, 1.0));
  fragColor = vec4(outc, 1.0);
}
