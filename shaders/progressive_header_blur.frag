#version 460 core
#include <flutter/runtime_effect.glsl>

// Flutter supplies the input texture's dimensions and sampler.
// The other values are the actual header height, peak sigma and pass axis.
uniform vec2 u_size;
uniform float u_height;
uniform float u_sigma;
uniform float u_axis;
uniform sampler2D u_backdrop;
out vec4 frag_color;

vec4 readBackdrop(vec2 uv) {
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return texture(u_backdrop, uv);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 uv = p / u_size;
  float fade = 1.0 - smoothstep(0.30, 1.0, p.y / max(u_height, 1.0));
  float sigma = u_sigma * fade;
  if (sigma < 0.2) {
    frag_color = readBackdrop(uv);
    return;
  }
  vec2 axis = vec2(1.0 - u_axis, u_axis) / u_size;
  // A bounded separable Gaussian approximation. No tint or alpha mask.
  vec4 sum = vec4(0.0);
  float total = 0.0;
  for (int i = -12; i <= 12; ++i) {
    float k = float(i) * 0.25;
    float w = exp(-0.5 * k * k);
    sum += readBackdrop(uv + axis * (k * sigma)) * w;
    total += w;
  }
  frag_color = sum / total;
}
