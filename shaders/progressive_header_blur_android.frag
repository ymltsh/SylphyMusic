#version 460 core
#include <flutter/runtime_effect.glsl>

// Original implementation for SylphyMusic. Flutter owns the input sampler and
// its physical size. Flutter 3.47+ stores GLES render targets top-down too.
uniform vec2 u_size;
uniform float u_top;
uniform float u_height;
uniform float u_max_sigma;
uniform float u_pass;
uniform sampler2D u_backdrop;
out vec4 frag_color;

vec4 samplePixel(vec2 p) {
    vec2 safe = clamp(p, vec2(0.5), max(u_size - vec2(0.5), vec2(0.5)));
    return texture(u_backdrop, safe / max(u_size, vec2(1.0)));
}

vec4 samplePair(vec2 p, vec2 offset) {
    return samplePixel(p + offset) + samplePixel(p - offset);
}

// Four inner and eight outer samples plus the center. Weights sum to
// one and the variance on each axis is 2 * .10 + 16 * .05 = 1.
// Rotate the larger disk by 22.5 degrees to avoid repeating a square
// sampling grid. Splitting the variance preserves the target blur width.
vec4 diskBlur(vec2 p, vec4 center, float sigma) {
    vec2 x = u_pass > 0.5
        ? vec2(0.375, 0.0)
        : vec2(0.85647, 0.35475);
    x *= sigma;
    vec2 y = vec2(-x.y, x.x);
    return center * 0.20
        + (samplePair(p, x) + samplePair(p, y)) * 0.10
        + (samplePair(p, 2.0 * x) + samplePair(p, 2.0 * y)
           + samplePair(p, 1.414214 * (x + y))
           + samplePair(p, 1.414214 * (x - y))) * 0.05;
}

void main() {
    vec2 p = FlutterFragCoord().xy;
    // The input can be the full root backdrop or a local render target.
    float top = clamp(u_top, 0.0, max(u_size.y - u_height, 0.0));
    float y = clamp((p.y - top) / max(u_height, 1.0), 0.0, 1.0);
    float sigma = u_max_sigma * (1.0 - smoothstep(0.10, 1.0, y));
    vec4 center = samplePixel(p);
    vec4 result = center;
    if (sigma > 0.3) {
        result = mix(center, diskBlur(p, center, sigma),
                     smoothstep(0.3, 0.8, sigma));
    }
    frag_color = result;
}
