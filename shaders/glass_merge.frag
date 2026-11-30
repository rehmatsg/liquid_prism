// Optical profile, five-band dispersion and key/fill color equations adapted
// from GPUI glass contributors (BSD-3-Clause). See THIRD_PARTY_NOTICES.md.
#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec2 u_textureSize;
uniform vec4 u_merge;
uniform vec4 u_cluster;
uniform vec4 u_members[104];
uniform sampler2D u_backdrop;
out vec4 frag_color;

vec2 u_origin;
vec2 u_extent;
vec4 u_transform;
vec4 u_optics;
vec4 u_tint;
vec4 u_finish;
vec4 u_geometry;
vec4 u_material;
vec4 u_tintRed;
vec4 u_tintGreen;
vec4 u_tintBlue;
vec4 u_state;
const vec4 u_shapeA = vec4(0.);
const vec4 u_shapeB = vec4(0.);
const vec4 u_shapeC = vec4(0.);
const vec4 u_shapeD = vec4(0.);
vec4 u_curve[65];
vec4 u_derived[4];
vec4 u_face;
vec4 u_frost;
float u_headroom;
float g_weights[8];

#include "glass_core.glsl"

vec4 evalMemberSdf(vec4 og, vec4 tr, vec4 go, vec2 screen, float dpr) {
    float det = tr.x * tr.w - tr.y * tr.z;
    if (abs(det) < 0.00001) return vec4(1e5, 0., 0., 0.);
    mat2 inv = mat2(tr.w, -tr.z, -tr.y, tr.x) / det;
    vec2 local = inv * (screen - og.xy) / dpr;
    vec2 halfExt = og.zw * 0.5;
    float r = min(go.x, min(halfExt.x, halfExt.y));
    vec2 rel = local - halfExt;
    vec2 q = abs(rel) - halfExt + r;
    float dLocal;
    vec2 nLocal;
    float nLen = 1.;
    if (q.x > 0. && q.y > 0.) {
        bool superCorner = go.y > 0.5 && r > 0.5 && r < min(halfExt.x, halfExt.y) - 0.5;
        if (superCorner) {
            const float p = 2.35;
            vec2 qp = pow(max(q, vec2(0.0001)), vec2(p));
            float s = qp.x + qp.y;
            float dist = pow(s, 1. / p);
            dLocal = dist - r;
            vec2 grad = pow(max(q, vec2(0.0001)), vec2(p - 1.));
            nLocal = sign(rel) * normalize(grad);
        } else {
            dLocal = length(q) - r;
            nLocal = sign(rel) * normalize(max(q, vec2(0.0001)));
        }
    } else {
        dLocal = max(q.x, q.y) - r;
        nLocal = q.x > q.y ? vec2(sign(rel.x), 0.) : vec2(0., sign(rel.y));
        nLen = smoothstep(0., 1., abs(q.x - q.y));
    }
    vec2 gWorld = mat2(inv[0][0], inv[1][0], inv[0][1], inv[1][1]) * nLocal;
    float gLen = length(gWorld);
    if (gLen < 0.00001) return vec4(dLocal, 0., 0., 0.);
    return vec4(dLocal / gLen, gWorld / gLen, nLen);
}

vec3 gradeMemberFace(
    vec3 color,
    vec4 mat,
    vec4 face,
    vec4 tR,
    vec4 tG,
    vec4 tB
) {
    vec3 outColor = color;
    if (mat.x > .5 && mat.x < 2.5) {
        bool dark = mat.y > .5;
        bool clear = mat.x > 1.5;
        float value = dot(outColor, vec3(.2126, .7152, .0722));
        float black = clear || dark ? .125 : .4000000059604645;
        float white = clear ? 1.0800000429153442 :
            (dark ? 1.125 : 1.0299999713897705);
        float saturation = clear ? 1.059999942779541 :
            (dark ? 1.2999999523162842 : 1.2000000476837158);
        float tone = mix(black, white, value);
        if (!clear && !dark) tone = .4 + value * (.627 - .035 * value);
        if (!clear && !dark && u_headroom > 1.)
            tone = mix(tone, .4 + .63 * value, hdrAmount());
        if (!clear && dark) tone = .125 + value * (.97 + (face.z - .97) * value);
        outColor = (outColor - vec3(value)) * saturation + tone;
        float fill = clear ? 0. : face.x;
        outColor = mix(outColor, vec3(face.w), fill);
        if (!clear && !dark) outColor = .4 + (outColor - .4) * face.z;
        float fw = (dark || mat.x < .5 || mat.x > 2.5)
            ? 1.
            : 1. + (clear ? .08 : .03) * hdrAmount();
        outColor = clamp(outColor, 0., fw);
    }
    if (mat.w > 0.) {
        vec4 inp = vec4(outColor, 1.);
        vec3 tinted = clamp(
            vec3(dot(tR, inp), dot(tG, inp), dot(tB, inp)),
            0.,
            1.
        );
        outColor = mix(outColor, tinted, mat.w);
    }
    return outColor;
}

vec3 srgbToLinear(vec3 c) {
    vec3 lo = c / 12.92;
    vec3 hi = pow(max((c + 0.055) / 1.055, vec3(0.)), vec3(2.4));
    return mix(lo, hi, step(vec3(0.04045), c));
}

vec3 linearToSrgb(vec3 c) {
    vec3 lo = c * 12.92;
    vec3 hi = 1.055 * pow(max(c, vec3(0.)), vec3(1. / 2.4)) - 0.055;
    return mix(lo, hi, step(vec3(0.0031308), c));
}

vec3 linearToOklab(vec3 c) {
    float l = 0.4122214708 * c.r + 0.5363325363 * c.g + 0.0514459929 * c.b;
    float m = 0.2119034982 * c.r + 0.6806995451 * c.g + 0.1073969566 * c.b;
    float s = 0.0883024619 * c.r + 0.2817188376 * c.g + 0.6299787005 * c.b;
    float l_ = pow(max(l, 0.), 1. / 3.);
    float m_ = pow(max(m, 0.), 1. / 3.);
    float s_ = pow(max(s, 0.), 1. / 3.);
    return vec3(
        0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
        1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
        0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_
    );
}

vec3 oklabToLinear(vec3 c) {
    float l_ = c.x + 0.3963377774 * c.y + 0.2158037573 * c.z;
    float m_ = c.x - 0.1055613458 * c.y - 0.0638541728 * c.z;
    float s_ = c.x - 0.0894841775 * c.y - 1.2914855480 * c.z;
    float l = l_ * l_ * l_;
    float m = m_ * m_ * m_;
    float s = s_ * s_ * s_;
    return vec3(
        +4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
    );
}

vec3 blendMemberFaces(vec3 color, int count) {
    vec3 accLab = vec3(0.);
    float maxWhite = 1.;
    for (int i = 0; i < 8; i++) {
        if (i >= count) break;
        float w = g_weights[i];
        if (w <= 0.0001) continue;
        vec3 graded = gradeMemberFace(
            color,
            u_members[i * 13 + 5],
            u_members[i * 13 + 10],
            u_members[i * 13 + 6],
            u_members[i * 13 + 7],
            u_members[i * 13 + 8]
        );
        maxWhite = max(maxWhite, max(graded.r, max(graded.g, graded.b)));
        accLab += linearToOklab(srgbToLinear(max(graded, vec3(0.)))) * w;
    }
    vec3 linear = max(oklabToLinear(accLab), vec3(0.));
    return clamp(linearToSrgb(linear), vec3(0.), vec3(maxWhite));
}

void shadeMergedGlass() {
    int count = int(u_merge.x + 0.5);
    if (count <= 0) {
        frag_color = vec4(0.);
        return;
    }
    float spacing = u_merge.y;
    float dpr = u_merge.z;
    u_headroom = u_merge.w;
    vec2 screen = FlutterFragCoord().xy;

    u_origin = u_cluster.xy;
    u_extent = u_cluster.zw;
    u_transform = vec4(1., 0., 0., 1.);
    vec2 local = (screen - u_origin) / dpr;

    float ds[8];
    vec2 ns[8];
    float lens[8];
    for (int i = 0; i < 8; i++) {
        if (i >= count) {
            ds[i] = 1e5;
            ns[i] = vec2(0.);
            lens[i] = 0.;
            continue;
        }
        vec4 s = evalMemberSdf(
            u_members[i * 13],
            u_members[i * 13 + 1],
            u_members[i * 13 + 2],
            screen,
            dpr
        );
        ds[i] = s.x;
        ns[i] = s.yz;
        lens[i] = s.w;
    }

    float d = ds[0];
    vec2 normal = ns[0];
    float nLen = lens[0];
    float dMin = ds[0];
    for (int i = 1; i < 8; i++) {
        if (i >= count) break;
        float di = ds[i];
        vec2 ni = ns[i];
        float li = lens[i];
        dMin = min(dMin, di);
        float kEff = spacing * max(0., 0.5 * (1. - dot(normal, ni)));
        float h = kEff > 0.0001 ? max(kEff - abs(d - di), 0.) / kEff : 0.;
        float wPrev = d < di ? (1. - 0.5 * h) : (0.5 * h);
        d = min(d, di) - h * h * kEff * 0.25;
        vec2 grad = normal * (wPrev * nLen) + ni * ((1. - wPrev) * li);
        float gLen = length(grad);
        normal = gLen > 0.0001 ? grad / gLen : vec2(0.);
        nLen = smoothstep(0., 0.35, gLen);
    }

    float tau = max(spacing * 0.9, 14.);
    float cutoff = tau * 3.2;
    float wSum = 0.;
    for (int i = 0; i < 8; i++) {
        if (i >= count) {
            g_weights[i] = 0.;
            continue;
        }
        float delta = ds[i] - dMin;
        float w = exp(-delta / tau);
        float window = 1. - smoothstep(cutoff * 0.65, cutoff, delta);
        w *= window;
        if (delta > 0.0001) {
            float pairGap = ds[i] + max(dMin, 0.);
            w *= smoothstep(spacing * 0.56, spacing * 0.14, pairGap);
        }
        g_weights[i] = w;
        wSum += w;
    }
    float invW = 1. / max(wSum, 0.0001);
    for (int i = 0; i < 8; i++) {
        g_weights[i] *= invW;
    }

    float edgeWidth = 0.;
    float refraction = 0.;
    float frostSigma = 0.;
    float dispersion = 0.;
    vec4 tint = vec4(0.);
    vec4 finish = vec4(0.);
    float cornerRadius = 0.;
    float reflectionReach = 0.;
    float brightness = 0.;
    vec4 material = vec4(0.);
    float press = 0.;
    float presence = 0.;
    vec4 face = vec4(0.);
    vec4 frost = vec4(0.);
    float hasFillFlag = 0.;
    float rimEnd = 0.;
    float minExtent = 0.;
    vec2 radialSum = vec2(0.);

    for (int i = 0; i < 8; i++) {
        if (i >= count) break;
        float w = g_weights[i];
        if (w <= 0.0001) continue;
        vec4 og = u_members[i * 13];
        vec4 tr = u_members[i * 13 + 1];
        vec4 go = u_members[i * 13 + 2];
        vec4 ti = u_members[i * 13 + 3];
        vec4 fi = u_members[i * 13 + 4];
        vec4 ma = u_members[i * 13 + 5];
        vec4 st = u_members[i * 13 + 9];
        vec4 fa = u_members[i * 13 + 10];
        vec4 fr = u_members[i * 13 + 11];
        vec4 pr = u_members[i * 13 + 12];

        cornerRadius += go.x * w;
        edgeWidth += go.z * w;
        refraction += go.w * w;
        tint += ti * w;
        finish += fi * w;
        material += ma * w;
        press += st.x * w;
        dispersion += st.y * w;
        reflectionReach += st.z * w;
        brightness += st.w * w;
        face += fa * w;
        if (fr.w >= 0.) {
            frost += fr * w;
            hasFillFlag += w;
        }
        presence += pr.x * w;
        rimEnd += pr.y * w;
        frostSigma += pr.z * w;
        minExtent += min(og.z, og.w) * w;

        vec2 centerPx = og.xy + mat2(tr.x, tr.z, tr.y, tr.w) * (og.zw * 0.5) * dpr;
        vec2 cRel = (screen - centerPx) / dpr;
        float cLen = length(cRel);
        if (cLen > 0.0001) {
            radialSum += (cRel / cLen) * w;
        }
    }

    u_optics = vec4(edgeWidth, refraction, frostSigma, dispersion);
    u_tint = tint;
    u_finish = finish;
    u_geometry = vec4(cornerRadius, dpr, reflectionReach, brightness);
    u_material = vec4(material.x, material.y, material.z, 0.);
    u_tintRed = vec4(0.);
    u_tintGreen = vec4(0.);
    u_tintBlue = vec4(0.);
    u_state = vec4(press, 0., 1. - presence, 0.);
    u_face = face;
    u_frost = hasFillFlag > 0.001
        ? vec4(frost.xyz, frost.w / max(hasFillFlag, 0.001))
        : vec4(0., 0., 0., -1.);

    float safeMin = max(minExtent, 1.);
    float edge = min(edgeWidth, safeMin * 0.49);
    float disp = min(refraction, safeMin * 0.55);
    float sigma = frostSigma * dpr;
    float rimWidth = max(min(4., safeMin * 0.25), 0.001);
    u_derived[0] = vec4(
        1. / max(edge, 0.001),
        disp,
        dispersion * (2. + disp * 0.12) * dpr,
        0.2025 * frostSigma * frostSigma * dpr * dpr
    );
    u_derived[1] = vec4(
        sigma,
        max(2.25, 0.09 * sigma * sigma),
        4.84 * sigma * sigma,
        0.
    );
    u_derived[2] = vec4(
        rimWidth,
        rimEnd,
        frostSigma * 0.85,
        min(cornerRadius, safeMin * 0.5)
    );
    u_derived[3] = vec4(
        rimEnd,
        1. / dpr,
        1.,
        0.
    );

    float aa = 1. / dpr;
    #if defined(IMPELLER_GRAPHICS_BACKEND)
    aa = max(fwidth(d), 0.0001);
    #endif

    float depth = max(-d, 0.);
    float t = clamp(1. + d * u_derived[0].x, 0., 1.);
    float profile = 1. - sqrt(max(1. - t * t, 0.));
    vec2 direction = vec2(0.);
    vec2 offset = vec2(0.);
    if (profile > 0.) {
        vec2 radial = length(radialSum) > 0.0001 ? normalize(radialSum) : normal;
        direction = mix(normal, radial, u_finish.w);
        direction = direction / max(length(direction), 0.0001) * nLen;
        offset = direction * disp * profile;
    }

    vec2 samplePoint = scenePoint(local - offset);
    vec2 dx = vec2(1., 0.);
    vec2 dy = vec2(0., 1.);
    #if defined(IMPELLER_GRAPHICS_BACKEND)
    dx = dFdx(samplePoint);
    dy = dFdy(samplePoint);
    #endif

    float coverage = clamp(0.5 - d / aa, 0., 1.);
    vec4 rim = exteriorRim(d, normal, aa, coverage, local);
    float pres = clamp(presence, 0., 1.);
    if (coverage < 0.001) {
        frag_color = completeFill(rim * pres, screen);
        return;
    }

    vec3 color = sampleGlass(
        samplePoint,
        dx,
        dy,
        direction,
        normal,
        profile,
        d,
        depth,
        false
    );
    color = fillGlass(color, local, -offset, normal, d, aa);
    color = gradeInput(color);
    color = reflectGlass(color, local, normal, d, depth);
    color = blendMemberFaces(color, count);
    vec2 shadedNormal = normal * nLen;
    if (u_face.y > 0.) color = shadeInnerRing(color, d, shadedNormal, depth);
    color = mirrorSurroundings(color, local, shadedNormal, depth);
    color = lightGlass(color, shadedNormal, depth, aa, 0.);
    color = bleedGlass(color, local, d, aa);
    color = gradePressed(color);
    color = hdrRim(color, normal, depth);
    frag_color = completeFill(
        vec4(color * coverage + rim.rgb, coverage + rim.a) * pres,
        screen
    );
}

void main() { shadeMergedGlass(); }
