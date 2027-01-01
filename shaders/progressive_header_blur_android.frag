#version 460 core
#include <flutter/runtime_effect.glsl>

// Original implementation for SylphyMusic. Flutter owns the input sampler and
// its physical size. Flutter 3.47+ stores GLES render targets top-down too.
uniform vec2 u_size;
uniform float u_top;
uniform float u_height;
uniform float u_max_sigma;
uniform float u_axis;
uniform float u_wide;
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
    float sigma = u_max_sigma * (1.0 - smoothstep(0.10, 1.0, y));
    vec4 center = samplePixel(p);
    vec4 result = center;
    vec2 axis = mix(vec2(1.0, 0.0), vec2(0.0, 1.0), u_axis);
    // Gaussian variances add. The first pair covers adjacent texels;
    // its sigma is at least 0.60 times the spacing of the wide samples.
    float narrow = min(sigma, max(2.0, 0.16 * sigma));
    if (u_wide > 0.5) {
        float wide = sqrt(max(0.0, sigma * sigma - narrow * narrow));
        if (wide > 0.3) {
            vec2 stepUV = axis * (wide / 3.75);
            // Normalized Gaussian at 1/3.75 sigma intervals, through +/-3 sigma.
            result = center * 0.106608452;
            result += (samplePixel(p + 1.0 * stepUV) + samplePixel(p - 1.0 * stepUV)) * 0.102884524;
            result += (samplePixel(p + 2.0 * stepUV) + samplePixel(p - 2.0 * stepUV)) * 0.092475206;
            result += (samplePixel(p + 3.0 * stepUV) + samplePixel(p - 3.0 * stepUV)) * 0.077413624;
            result += (samplePixel(p + 4.0 * stepUV) + samplePixel(p - 4.0 * stepUV)) * 0.060356817;
            result += (samplePixel(p + 5.0 * stepUV) + samplePixel(p - 5.0 * stepUV)) * 0.043828045;
            result += (samplePixel(p + 6.0 * stepUV) + samplePixel(p - 6.0 * stepUV)) * 0.029641126;
            result += (samplePixel(p + 7.0 * stepUV) + samplePixel(p - 7.0 * stepUV)) * 0.018670422;
            result += (samplePixel(p + 8.0 * stepUV) + samplePixel(p - 8.0 * stepUV)) * 0.010952933;
            result += (samplePixel(p + 9.0 * stepUV) + samplePixel(p - 9.0 * stepUV)) * 0.005984440;
            result += (samplePixel(p + 10.0 * stepUV) + samplePixel(p - 10.0 * stepUV)) * 0.003045324;
            result += (samplePixel(p + 11.0 * stepUV) + samplePixel(p - 11.0 * stepUV)) * 0.001443312;
        }
    } else if (narrow > 0.3) {
        // Bilinear taps combine consecutive Gaussian weights so no
        // source pixel inside the narrow kernel is skipped.
        float inv = 0.5 / (narrow * narrow);
        float ratio = exp(-inv);
        float ratio_step = ratio * ratio;
        float weight = 1.0;
        vec4 sum = center;
        float total = 1.0;
        for (int i = 0; i < 9; ++i) {
            float first = float(i * 2 + 1);
            if (first > ceil(3.0 * narrow)) {
                break;
            }
            float w1 = weight * ratio;
            ratio *= ratio_step;
            float w2 = w1 * ratio;
            ratio *= ratio_step;
            weight = w2;
            if (first + 1.0 > ceil(3.0 * narrow)) {
                w2 = 0.0;
            }
            float pair_weight = w1 + w2;
            float distance = first + w2 / max(pair_weight, 1e-8);
            vec2 delta = axis * distance;
            sum += (samplePixel(p + delta) + samplePixel(p - delta)) * pair_weight;
            total += 2.0 * pair_weight;
        }
        result = mix(center, sum / total, smoothstep(0.3, 0.8, narrow));
    }
    frag_color = result;
}
