// Color Splash / State pass. iChannel1 = this pass, last frame. Only row 0 is used:
//  texel 0      : (trigger value last frame, spawn counter, seconds since the last spawn, 0)
//  texel 1..8   : one splat each: (age s, seed, hit strength, alive 0/1)
// A spawn = the trigger envelope jumps up (a new hit), is above threshold, and the cooldown has passed.
// Every pixel of row 0 sees the same uniforms and the same last-frame texel 0, so they all agree.
uniform float threshold;
uniform float cooldown;
uniform int perHit;
uniform int trigger;

#define SLOTS 8

float trig(){ return trigger == 1 ? uSnare : (trigger == 2 ? uHat : uKick); }

void mainImage(out vec4 fragColor, in vec2 fragCoord){
  ivec2 ip = ivec2(fragCoord);
  if (ip.y > 0 || ip.x > SLOTS) { fragColor = vec4(0.0); return; }
  float dt = clamp(iTimeDelta, 0.0, 0.1);
  vec4 h = iFrame == 0 ? vec4(0.0, 0.0, 99.0, 0.0) : texelFetch(iChannel1, ivec2(0, 0), 0);
  float k = trig();
  bool hit = k > threshold && k > h.x + 0.06 && h.z >= cooldown;
  int n = clamp(perHit, 1, 4);
  if (ip.x == 0) {
    float cnt = h.y + (hit ? float(n) : 0.0);
    if (cnt >= 1024.0) cnt -= 1024.0;              // half-float buffers: keep the counter exact
    fragColor = vec4(k, cnt, hit ? 0.0 : min(h.z + dt, 99.0), 0.0);
    return;
  }
  vec4 s = iFrame == 0 ? vec4(99.0, 0.0, 0.0, 0.0) : texelFetch(iChannel1, ip, 0);
  s.x = min(s.x + dt, 99.0);
  if (hit) {
    int slot = ip.x - 1;
    for (int j = 0; j < 4; j++) {
      if (j >= n) break;
      int target = int(mod(h.y + float(j), float(SLOTS)));
      if (target == slot) s = vec4(0.0, h.y + float(j), clamp(k, 0.0, 1.5), 1.0);
    }
  }
  fragColor = s;
}
