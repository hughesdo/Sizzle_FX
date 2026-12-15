// Orb Shockwave: refractive prism rings leave a round masked object on the beat; halo breathes around it.
uniform float refract;
uniform float dispersion;
uniform float rings;
uniform float reach;
uniform float ringWidth;
uniform int   ringCount;
uniform float halo;
uniform float haloWidth;
uniform float size;
uniform vec3  colorA;
uniform vec3  colorB;
uniform float idle;

void mainImage(out vec4 fragColor, in vec2 fragCoord){
  vec2 uv = fragCoord / iResolution.xy;
  float asp = iResolution.x / iResolution.y;
  vec2 c = uMaskCentroid;
  float R = max(0.5 * (uMaskBBox.w - uMaskBBox.y) * size, 0.01);   // orb radius in uv-y units
  vec2 q = (uv - c) * vec2(asp, 1.0);
  float r = length(q);
  vec2 dir = q / max(r, 1e-5);
  float x = r / R;                                                    // 1.0 at the orb's edge
  // rings ride the beat grid; strength = the kick or the sustained loudness (a kick has decayed before its ring is out)
  float k = clamp(idle + (1.0 - idle) * max(uAudio, 0.9 * uLevel * uReact), 0.0, 1.5);

  float m = maskAt(uv);
  float outside = smoothstep(0.97, 1.05, x) * (1.0 - smoothstep(0.3, 0.8, m));
  if (uHasMask < 0.5) outside = 0.0;

  // --- rings travel from the edge (x=1) to reach, one set per beat
  float bend = 0.0, light = 0.0;
  for (int i = 0; i < 4; i++){
    if (i >= ringCount) break;
    float ph = fract(uBeat + float(i) / float(ringCount));
    float pos = 1.0 + ph * (reach - 1.0);
    float w = ringWidth * (0.6 + 1.4 * ph);                           // rings widen as they travel
    float z = (x - pos) / w;
    float band = exp(-z * z);
    float life = (1.0 - ph) * (1.0 - ph) * smoothstep(0.0, 0.06, ph);
    bend += -z * band * 1.6487 * life;                                // derivative of a gaussian: a lens bump
    light += band * life;
  }
  bend *= outside * k;
  light *= outside * k;

  // --- refraction with a prism split (red bends more, blue less)
  vec2 o = dir * bend * refract / 1080.0 / vec2(asp, 1.0);
  float sp = dispersion * 0.6;
  float cr = texture(iChannel0, clamp(uv - o * (1.0 + sp), 0.0, 1.0)).r;
  float cg = texture(iChannel0, clamp(uv - o, 0.0, 1.0)).g;
  float cb = texture(iChannel0, clamp(uv - o * (1.0 - sp), 0.0, 1.0)).b;
  vec3 col = vec3(cr, cg, cb);

  // --- light: thin tinted ring, colour drifts around the orb
  float ang = atan(q.y, q.x);
  float hm = 0.5 + 0.5 * sin(ang * 2.0 + iTime * 0.7 + uBarPh * 6.2832);
  vec3 tint = mix(colorA, colorB, hm);
  col += tint * light * rings;

  // --- halo hugging the outside of the orb
  float hz = max(x - 1.0, 0.0) / haloWidth;
  float h = exp(-hz * hz) * smoothstep(0.96, 1.02, x) * (1.0 - smoothstep(0.3, 0.8, m));
  if (uHasMask < 0.5) h = 0.0;
  col += mix(colorB, colorA, hm) * h * halo * (0.2 + 0.8 * k);

  fragColor = vec4(col, 1.0);
}
