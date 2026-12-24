// Me fragment shader base
// Extracted from Strada Passo Sera game.js
// Handles: fog, aerial scattering, ambient lighting, shadow coverage, surface lighting

float sat(float x) { return clamp(x, 0., 1.); }
float sq(float x) { return x * x; }
vec3 safeNorm(vec3 x) { return x * inversesqrt(max(1.e-8, dot(x, x))); }

float sunShaft(vec3 v) {
  float k = max(0., dot(v, sun));
  return k * k * k * k;
}

vec3 fogTint(vec3 v) {
  float k = sunShaft(v);
  return mist * (.78 + .22 * k) + vec3(.132, .082, .027) * k * (1. - rainCloud);
}

vec3 aerial(vec3 col, vec3 p) {
  vec3 ray = p - cameraPosition;
  float dist = length(ray);
  float thick = .00082 + forest * .00197 + rainCloud * .00581;
  float haze = 1. - exp(-dist * thick);
  float falloff = smoothstep(.64, 1., dist / sight);
  return mix(col, fogTint(ray / max(.001, dist)), haze + falloff * (1. - haze) * .56);
}

vec3 ambientLight(vec3 n, vec3 p) {
  return bounce * (.847 + .306 * n.y + .055 * n.x) * mix(1., .452, under);
}

float coverageAt(sampler2D atlas, vec3 s) {
  float g = abs(s.x - .5) + abs(s.y - .5);
  if (g > .50 || s.z < 0. || s.z >= 1.) return 1.;
  if (passId > .5) return texture(atlas, s);
  vec2 t = vec2(shadePixel, shadePixel * 1.6);
  vec2 o = vec2(.749, .36);
  float a = texture(atlas, s + vec3(o * t, 0.));
  a += texture(atlas, s - vec3(o * t, 0.));
  if (shadePixel > .000635) return mix(a * .5, 1., smoothstep(.405, .50, g));
  a += texture(atlas, s + vec3(vec2(-o.y, o.x) * t, 0.));
  a += texture(atlas, s - vec3(vec2(-o.y, o.x) * t, 0.));
  return mix(a * .25, 1., smoothstep(.405, .50, g));
}

float staticShadow(vec3 p) {
  vec3 here = (shadeVP * vec4(p, 1.)).xyz * .5 + .5;
  float sunlit = coverageAt(shadeDepth, here);
  if (shadeHistory > 0.) {
    vec3 last = (shadeLastVP * vec4(p, 1.)).xyz * .5 + .5;
    sunlit = mix(sunlit, coverageAt(shadeLast, last), shadeHistory);
  }
  return sunlit;
}

float surfaceLight(vec3 p, vec3 n) {
  float sh = staticShadow(p + n * .036 + sun * .034);
  return sh * (1. - under * .993);
}