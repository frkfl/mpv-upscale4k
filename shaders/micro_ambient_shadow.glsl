// Tiny ambient occlusion
// Compares each pixel to the average of a small
//
// mas_shadow_str:    darkening of concave pixels (valleys, pores).
// mas_highlight_str: brightening of convex pixels (ridges, peaks).
//                    Keeping this lower than shadow gives an AO feel.
// mas_radius:        ring radius in OUTPUT pixels.  1.5 targets micro-
//                    texture; 3-4 addresses larger surface curvature.

//!PARAM mas_shadow_str
//!TYPE float
//!MINIMUM 0.0
//!MAXIMUM 1.0
0.30

//!PARAM mas_highlight_str
//!TYPE float
//!MINIMUM 0.0
//!MAXIMUM 1.0
0.15

//!PARAM mas_radius
//!TYPE float
//!MINIMUM 0.5
//!MAXIMUM 4.0
1.5

//!HOOK OUTPUT
//!BIND HOOKED
//!DESC [Custom] Micro-shadow ambient occlusion

// Luma weights (BT.2020)
const vec3 LW = vec3(0.2627, 0.6780, 0.0593);
float luma(vec3 c) { return dot(c, LW); }

vec4 hook() {
    vec2 uv = HOOKED_pos;
    vec2 r  = mas_radius * HOOKED_pt;
    vec3 c  = HOOKED_tex(uv).rgb;
    float Yc = luma(c);

    // 8-tap ring, all taps at equal radius
    float Yring = 0.0;
    Yring += luma(HOOKED_tex(uv + r * vec2( 1.000,  0.000)).rgb);
    Yring += luma(HOOKED_tex(uv + r * vec2(-1.000,  0.000)).rgb);
    Yring += luma(HOOKED_tex(uv + r * vec2( 0.000,  1.000)).rgb);
    Yring += luma(HOOKED_tex(uv + r * vec2( 0.000, -1.000)).rgb);
    Yring += luma(HOOKED_tex(uv + r * vec2( 0.707,  0.707)).rgb);
    Yring += luma(HOOKED_tex(uv + r * vec2(-0.707,  0.707)).rgb);
    Yring += luma(HOOKED_tex(uv + r * vec2( 0.707, -0.707)).rgb);
    Yring += luma(HOOKED_tex(uv + r * vec2(-0.707, -0.707)).rgb);
    Yring /= 8.0;

    // diff < 0: pixel sits in a local valley  → shadow
    // diff > 0: pixel sits on a local peak   → highlight
    float diff = Yc - Yring;

    // Gate: flat areas get nothing (avoids amplifying quantization noise)
    float gate  = smoothstep(0.003, 0.012, abs(diff));
    float str   = (diff < 0.0) ? mas_shadow_str : mas_highlight_str;
    float delta = diff * str * gate;

    return vec4(clamp(c + vec3(delta), 0.0, 1.0), HOOKED_tex(uv).a);
}
