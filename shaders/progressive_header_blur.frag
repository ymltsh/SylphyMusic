#version 460 core
#include <flutter/runtime_effect.glsl>

// Original implementation for SylphyMusic. Flutter owns the input sampler and
// its physical size. Flutter 3.47+ stores GLES render targets top-down too.
uniform vec2 u_size;
uniform float u_top;
uniform float u_height;
uniform float u_max_sigma;
uniform float u_axis;
uniform sampler2D u_backdrop;
out vec4 frag_color;

vec4 samplePixel(vec2 p) {
    vec2 safe = clamp(p, vec2(0.5), max(u_size - vec2(0.5), vec2(0.5)));
    return texture(u_backdrop, safe / max(u_size, vec2(1.0)));
}

void main() {
    vec2 p = FlutterFragCoord().xy;
    // The input can be the full root backdrop or a local render target.
    float top = clamp(u_top, 0.0, max(u_size.y - u_height, 0.0));
    float y = clamp((p.y - top) / max(u_height, 1.0), 0.0, 1.0);
    float sigma = u_max_sigma * (1.0 - smoothstep(0.25, 1.0, y));
    vec4 center = samplePixel(p);
    vec4 result = center;
    // Pair consecutive integer texels into one bilinear sample. Unlike the
    // old fixed sparse grid, each texel inside the Gaussian has a weight.
    // At most 54 pairs per side cover 3 sigma of the capped 36px kernel.
    if (sigma > 0.3) {
        vec2 axis = mix(vec2(1.0, 0.0), vec2(0.0, 1.0), u_axis);
        float inv = 0.5 / (sigma * sigma);
        float ratio = exp(-inv);
        float ratio_step = ratio * ratio;
        float weight = 1.0;
        vec4 sum = center;
        float total = 1.0;
        for (int i = 0; i < 54; ++i) {
            float first = float(i * 2 + 1);
            if (first > ceil(3.0 * sigma)) {
                break;
            }
            float w1 = weight * ratio;
            ratio *= ratio_step;
            float w2 = w1 * ratio;
            ratio *= ratio_step;
            weight = w2;
            if (first + 1.0 > ceil(3.0 * sigma)) {
                w2 = 0.0;
            }
            float pair_weight = w1 + w2;
            float distance = first + w2 / max(pair_weight, 1e-8);
            vec2 delta = axis * distance;
            sum += (samplePixel(p + delta) + samplePixel(p - delta)) * pair_weight;
            total += 2.0 * pair_weight;
        }
        result = mix(center, sum / total, smoothstep(0.3, 0.8, sigma));
    }
    frag_color = result;
}
