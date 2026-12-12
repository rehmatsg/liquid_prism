vec2 prismSampleUV(vec2 uv) {
    #ifdef IMPELLER_TARGET_OPENGLES
    #ifndef IMPELLER_OPENGLES_UNFLIPPED_DEPRECATED
    uv.y = 1.0 - uv.y;
    #endif
    #endif
    return uv;
}

vec3 srgbToLinear(vec3 c) {
    vec3 lo = c / 12.92;
    vec3 hi = pow(max((c + 0.055) / 1.055, vec3(1e-6)), vec3(2.4));
    return mix(lo, hi, step(vec3(0.04045), c));
}

vec3 linearToSrgb(vec3 c) {
    vec3 lo = c * 12.92;
    vec3 hi = 1.055 * pow(max(c, vec3(1e-6)), vec3(1. / 2.4)) - 0.055;
    return mix(lo, hi, step(vec3(0.0031308), c));
}

vec4 boxField(vec2 rel, vec2 halfExtent, float radius) {
    vec2 q = abs(rel) - halfExtent + radius;
    float d = min(max(q.x, q.y), 0.) + length(max(q, 0.)) - radius;
    vec2 n;
    float len = 1.;
    if (q.x > 0. && q.y > 0.) {
        n = sign(rel) * normalize(max(q, vec2(0.0001)));
    } else {
        n = q.x > q.y ? vec2(sign(rel.x), 0.) : vec2(0., sign(rel.y));
        len = smoothstep(0., 1., abs(q.x - q.y));
        n *= len;
    }
    return vec4(d, n, len);
}

vec3 spectralWeight(float t) {
    return vec3(clamp(t, 0., 1.), max(1. - abs(t), 0.), clamp(-t, 0., 1.));
}

float prismHdrAmount(float headroom) {
    return clamp((headroom - 1.) / .3, 0., 1.);
}

float prismFaceWhite(vec4 mat, float headroom) {
    if (mat.y > .5 || mat.x < .5 || mat.x > 2.5) return 1.;
    return 1. + (mat.x > 1.5 ? .08 : .03) * prismHdrAmount(headroom);
}

vec3 prismGradeFace(
    vec3 color,
    vec4 mat,
    vec4 face,
    float limit,
    vec4 tintRed,
    vec4 tintGreen,
    vec4 tintBlue,
    float headroom
) {
    if (mat.x > .5 && mat.x < 2.5) {
        bool dark = mat.y > .5;
        bool clear = mat.x > 1.5;
        float value = dot(color, vec3(.2126, .7152, .0722));
        float black = clear || dark ? .125 : .4000000059604645;
        float white = clear ? 1.0800000429153442 :
            (dark ? 1.125 : 1.0299999713897705);
        float saturation = clear ? 1.059999942779541 :
            (dark ? 1.2999999523162842 : 1.2000000476837158);
        float tone = mix(black, white, value);
        if (!clear && !dark) tone = .4 + value * (.627 - .035 * value);
        if (!clear && !dark && headroom > 1.)
            tone = mix(tone, .4 + .63 * value, prismHdrAmount(headroom));
        if (!clear && dark) tone = .125 + value * (.97 + (limit - .97) * value);
        color = (color - vec3(value)) * saturation + tone;
        float fill = clear ? 0. : face.x;
        color = mix(color, vec3(face.w), fill);
        if (!clear && !dark) color = .4 + (color - .4) * limit;
        color = clamp(color, 0., prismFaceWhite(mat, headroom));
    }
    if (mat.w > 0.) {
        vec4 inputColor = vec4(color, 1.);
        vec3 tinted = clamp(
            vec3(dot(tintRed, inputColor), dot(tintGreen, inputColor), dot(tintBlue, inputColor)),
            0.,
            1.
        );
        color = mix(color, tinted, mat.w);
    }
    return color;
}
