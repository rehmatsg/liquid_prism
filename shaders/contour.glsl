vec4 boxField(vec2 rel, vec2 halfExtent, float radius) {
    vec2 q = abs(rel) - halfExtent + radius;
    float d = min(max(q.x,q.y),0.) + length(max(q,0.)) - radius;
    vec2 n;
    float len = 1.;
    if (q.x > 0. && q.y > 0.) {
        n = sign(rel) * normalize(max(q,vec2(0.0001)));
    } else {
        n = q.x > q.y ? vec2(sign(rel.x),0.) : vec2(0.,sign(rel.y));
        len = smoothstep(0.,1.,abs(q.x-q.y));
        n *= len;
    }
    return vec4(d,n,len);
}
vec4 unevenBox(vec2 rel, vec2 halfExtent, vec4 radii) {
    vec4 field = boxField(rel, halfExtent, 0.);
    for (int i = 0; i < 4; i++) {
        vec2 corner = vec2(i == 1 || i == 2 ? 1. : -1., i < 2 ? -1. : 1.);
        float radius = radii[i];
        vec2 q = rel*corner - halfExtent + radius;
        if (radius > 0. && q.x > 0. && q.y > 0.) {
            float d = length(q) - radius;
            if (d > field.x) field = vec4(d, corner*normalize(q), 1.);
        }
    }
    return field;
}
vec4 unevenSuperellipse(vec2 p, vec2 rel) {
    vec4 rounded = unevenBox(rel, u_extent*.5, u_shapeB);
    if (-rounded.x > u_derived[3].w) return vec4(rounded.x, 0., 0., 0.);
    vec4 field = boxField(rel, u_extent*.5, 0.);
    for (int i = 0; i < 4; i++) {
        vec4 quadrant = u_curve[i*4];
        vec4 top = u_curve[i*4+1];
        vec4 right = u_curve[i*4+2];
        vec4 shape = u_curve[i*4+3];
        vec2 q = (p - quadrant.xy) * shape.zw;
        if (shape.x < 2. || q.x < 0. || q.y < 0.) continue;
        vec3 f = superellipseQuadrant(q, quadrant.zw, top, right,
            vec2(top.w, right.w), shape.xy, false);
        if (f.x > field.x) field = vec4(f.x, f.yz*shape.zw, 1.);
    }
    return field;
}
vec4 ellipseField(vec2 rel) {
    vec2 axes = max(u_extent*.5, vec2(1e-4));
    vec2 q = abs(rel);
    vec2 evolute = vec2(axes.x*axes.x-axes.y*axes.y)/axes*vec2(1.,-1.);
    vec2 t = vec2(.70710678);
    for (int i = 0; i < 4; i++) {
        vec2 center = evolute*t*t*t;
        vec2 w = q - center;
        t = clamp((w*length(axes*t-center)/max(length(w),1e-6) + center)/axes,
                  0., 1.);
        t /= max(length(t), 1e-6);
    }
    vec2 closest = axes*t;
    vec2 n = normalize(t/axes)*sign(rel);
    bool inside = dot(q/axes, q/axes) < 1.;
    float d = length(q-closest)*(inside ? -1. : 1.);
    float len = inside
        ? smoothstep(0., 1., length(max(q-max(evolute,0.),0.)))
        : 1.;
    return vec4(d, n*len, len);
}
void polygonEdge(vec2 p, vec2 a, vec2 b, inout vec4 nearest,
                 inout vec2 edgeNormal, inout vec2 other, inout ivec2 winding) {
    vec2 e = b - a;
    if (a.x > 1e8 || b.x > 1e8 || dot(e,e) < 1e-8) return;
    vec2 w = p - a;
    float h = clamp(dot(w,e)/dot(e,e),0.,1.);
    vec2 v = w - e*h;
    float dist = dot(v,v);
    vec2 outward = normalize(vec2(-e.y, e.x));
    if (dist < nearest.x) {
        if (dot(outward, edgeNormal) < .5) other.x = nearest.x;
        nearest = vec4(dist, v, 0.);
        edgeNormal = outward;
    } else if (dot(outward, edgeNormal) < .5) {
        other.x = min(other.x, dist);
    }
    float side = e.x*w.y - e.y*w.x;
    if (a.y <= p.y) {
        if (b.y > p.y && side > 0.) winding += ivec2(1);
    } else if (b.y <= p.y && side < 0.) {
        winding += ivec2(-1, 1);
    }
}
vec4 polygonField(vec2 p) {
    float count = u_curve[0].x;
    vec4 nearest = vec4(1e20, 0., 0., 0.);
    vec2 edgeNormal = vec2(0.);
    vec2 other = vec2(1e20, 0.);
    ivec2 winding = ivec2(0);
    vec2 a = vec2(1e9);
    for (int i = 1; i < 65; i++) {
        if (float(i*2-2) >= count) break;
        vec4 pair = u_curve[i];
        polygonEdge(p, a, pair.xy, nearest, edgeNormal, other, winding);
        polygonEdge(p, pair.xy, pair.zw, nearest, edgeNormal, other, winding);
        a = pair.zw;
    }
    bool inside = u_curve[0].y > .5 ? winding.y != winding.y / 2 * 2
                                    : winding.x != 0;
    float dist = sqrt(nearest.x);
    vec2 n = dist > 1e-4 ? nearest.yz/dist*(inside ? -1. : 1.) : edgeNormal;
    float len = inside ? smoothstep(0., 1., sqrt(other.x) - dist) : 1.;
    return vec4(inside ? -dist : dist, n*len, len);
}
vec4 contourField(vec2 p) {
    vec2 rel = p - u_extent*.5;
    if (u_state.y < 2.5) return unevenBox(rel, u_extent*.5, u_shapeB);
    if (u_state.y < 3.5) return unevenSuperellipse(p, rel);
    if (u_state.y < 4.5) return ellipseField(rel);
    return polygonField(p);
}
