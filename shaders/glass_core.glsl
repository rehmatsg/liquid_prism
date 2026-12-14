// Optical profile and lighting adapted from GPUI glass
// contributors (BSD-3-Clause). See THIRD_PARTY_NOTICES.md.
vec2 scenePoint(vec2 local) {
    return u_origin + mat2(u_transform.x, u_transform.z,
                          u_transform.y, u_transform.w) * local * u_geometry.y;
}
vec3 readScene(vec2 px) {
    vec2 uv = clamp(px, vec2(0.5), u_textureSize - 0.5) * (1. / u_textureSize);
    #ifdef IMPELLER_TARGET_OPENGLES
    #ifndef IMPELLER_OPENGLES_UNFLIPPED_DEPRECATED
    uv.y = 1.0 - uv.y;
    #endif
    #endif
    return texture(u_backdrop, uv).rgb;
}

float readAlpha(vec2 px) {
    vec2 uv = clamp(px, vec2(0.5), u_textureSize - 0.5) * (1. / u_textureSize);
    #ifdef IMPELLER_TARGET_OPENGLES
    #ifndef IMPELLER_OPENGLES_UNFLIPPED_DEPRECATED
    uv.y = 1.0 - uv.y;
    #endif
    #endif
    return texture(u_backdrop, uv).a;
}
vec3 readFill(vec2 px, vec3 fallback) {
    vec2 c = floor(px) + .5;
    vec4 a = vec4(readAlpha(c-vec2(1.,0.)), readAlpha(c),
                  readAlpha(c+vec2(1.,0.)), readAlpha(c+vec2(2.,0.)));
    vec4 m = step(.95, a);
    if (abs(m.x+m.y+m.z+m.w-1.) > .5) return fallback;
    vec3 fill = m.x > .5 ? a.yzw : (m.y > .5 ? a.zwx : (m.z > .5 ? a.wxy : a.xyz));
    return fill * (1./.9);
}
bool hasFill(vec2 px) {
    vec2 c = floor(px) + .5;
    return max(max(readAlpha(c-vec2(1.,0.)), readAlpha(c)),
               max(readAlpha(c+vec2(1.,0.)), readAlpha(c+vec2(2.,0.)))) > .5;
}
vec4 completeFill(vec4 color, vec2 screen) {
    if (u_frost.w < 0. || color.a > .999 || !hasFill(screen)) return color;
    return color + (1.-color.a)*vec4(readScene(screen),1.);
}
vec3 fillGlass(vec3 color, vec2 local, vec2 bend, vec2 normal, float d, float aa) {
    if (u_frost.w < 0.) return color;
    float len = length(normal);
    vec2 inner = local
        - (len > 0.0001 ? normal/len*max(d+3.5*aa,0.) : vec2(0.));
    vec3 fill = readFill(scenePoint(inner+bend), vec3(-1.));
    if (fill.r < 0.) fill = readFill(scenePoint(inner), color);
    vec3 directional = u_material.y > .5 ? min(color,fill) : max(color,fill);
    color = mix(color, directional, u_frost.x);
    return mix(color, fill, u_frost.y);
}
vec3 bleedGlass(vec3 color, vec2 local, float d, float aa) {
    if (u_frost.z <= 0.) return color;
    vec2 inset = vec2(.3*u_derived[2].w + 4.*aa);
    vec2 high = max(u_extent-inset, inset);
    vec3 fill = vec3(0.);
    for (int i = 0; i < 4; i++) {
        vec2 tap = vec2(i < 2 ? 1. : -1., mod(float(i),2.) < .5 ? 1. : -1.)
            * (u_frost.w*.70710678);
        fill += readFill(scenePoint(clamp(local+tap,inset,high)), vec3(0.));
    }
    vec3 bleed = .125 + .24*min(fill*.4, 1.);
    return mix(color, max(color,bleed), u_frost.z*clamp(-d/1.5,0.,1.));
}

vec3 filteredScene(vec2 p, vec2 dx, vec2 dy) {
    float dxx = dot(dx, dx);
    float dyy = dot(dy, dy);
    float stretch2 = max(dxx, dyy);
    float sigma = u_derived[1].x;
    if (stretch2 <= u_derived[1].y) return readScene(p);
    vec2 major = dxx > dyy ? dx : dy;
    major *= min(1., 16. / max(sqrt(stretch2), 0.0001));
    if (sigma >= 2. && stretch2 <= u_derived[1].z) {
        return (readScene(p - major * 0.28867513) + readScene(p + major * 0.28867513)) * 0.5;
    }
    vec3 result = vec3(0.);
    for (int i = 0; i < 4; i++) {
        result += readScene(p + major * ((float(i) + 0.5) * 0.25 - 0.5));
    }
    return result * 0.25;
}

#include "superellipse.glsl"
#include "contour.glsl"

vec4 shape(vec2 p) {
    if (u_state.y > 1.5) return contourField(p);
    vec2 rel = p - u_extent * 0.5;
    float radius = u_derived[2].w;
    if (u_state.y > .5) {
        vec2 qb = abs(rel) - u_extent*0.5 + radius;
        float roundDepth = -(min(max(qb.x,qb.y),0.) + length(max(qb,0.)) - radius);
        if (roundDepth > u_derived[3].w) return vec4(-roundDepth, 0., 0., 0.);
        return vec4(roundedSuperellipse(p), 1.);
    }
    return boxField(rel, u_extent * 0.5, radius);
}
float erfApprox(float x) {
    float a = abs(x);
    float t = 1./(1.+0.3275911*a);
    float y = 1.-((((1.061405429*t-1.453152027)*t+1.421413741)*t
                   -0.284496736)*t+0.254829592)*t*exp(-a*a);
    return x < 0. ? -y : y;
}
float ringShadow(float d, vec2 normal, float depth) {
    float x = d-8.*normal.y;
    if (abs(x) > 17.) return 0.;
    float g = 0.5*(erfApprox((x+2.)*0.14142136)-erfApprox((x-2.)*0.14142136));
    float facing = clamp((abs(normal.y)-0.5)/0.43969262,0.,1.);
    float gain = normal.y < 0. ? 1.5 : 1.70212766;
    return g*(1.-facing*clamp(gain*(1.-depth/8.),0.,1.));
}
float highlight(float direction, float depth, float width,
                float spread, float focus, float softness, float aa) {
    float ramp = 1. - clamp(depth / width, 0., 1.);
    float core = mix(step(0.0001,ramp),ramp,softness);
    float band = core * clamp((width-depth)/aa+0.5,0.,1.)
                      * clamp(depth/aa+0.5,0.,1.);
    float lobe = clamp((abs(direction)-spread)/(1.-spread),0.,1.) * band;
    return lobe / (1. + focus * (1.-lobe));
}
float faceWhite();
vec3 vibrantHighlight(vec3 color, float strength) {
    vec3 r = vec3(2.6492,-1.1803,-0.1189);
    vec3 g = vec3(-0.3507,1.8199,-0.1192);
    vec3 b = vec3(-0.3509,-1.1799,2.8809);
    float bias = 0.15;
    if (u_material.x > 2.5 || (u_material.x > 0.5 && u_material.x < 1.5)) {
        r = vec3(1.1202,-0.1894,-0.0190);
        g = vec3(-0.0563,0.9871,-0.0191);
        b = vec3(-0.0563,-0.1893,1.1574);
        bias = 0.1471;
    } else if (u_material.x > 1.5) {
        r = vec3(1.3192,-0.0478,-0.0047);
        g = vec3(-0.0142,1.2856,-0.0048);
        b = vec3(-0.0142,-0.0476,1.3285);
        bias = 0.2;
    }
    vec3 transformed = vec3(dot(color,r),dot(color,g),dot(color,b)) + bias;
    return mix(color,clamp(transformed,0.,faceWhite()),clamp(strength,0.,1.));
}
vec3 radiance(vec3 base, vec3 reflected, float weight) {
    float y = dot(base,vec3(0.2126,0.7152,0.0722));
    float peak = max(max(reflected.r,reflected.g),reflected.b);
    float y2 = y*y;
    vec3 absorption = base * (vec3(peak)-reflected);
    absorption *= min((y2*y2)*0.3,
        0.08/max(dot(absorption,vec3(0.2126,0.7152,0.0722)),1e-8));
    float response = weight / (1. + weight);
    return clamp(base + ((1.-base)*reflected
        *mix(1.,(1.-y)*(1.-y)*(1.-y)*(1.-y),0.65)-absorption)*response,0.,1.);
}
vec3 gradeInput(vec3 color) {
    float luma = dot(color,vec3(0.2126,0.7152,0.0722));
    color = clamp(mix(vec3(luma),color,u_finish.x),0.,1.);
    return clamp(mix(color,u_tint.rgb,u_tint.a) + u_geometry.w,0.,1.);
}
float hdrAmount() { return clamp((u_headroom-1.)/.3,0.,1.); }
float faceWhite() {
    if (u_material.y > .5 || u_material.x < .5 || u_material.x > 2.5) return 1.;
    return 1.+(u_material.x > 1.5 ? .08 : .03)*hdrAmount();
}
vec3 gradeFaceAt(vec3 color, float limit) {
    if (u_material.x > .5 && u_material.x < 2.5) {
        bool dark = u_material.y > .5;
        bool clear = u_material.x > 1.5;
        float value = dot(color,vec3(.2126,.7152,.0722));
        float black = clear || dark ? .125 : .4000000059604645;
        float white = clear ? 1.0800000429153442 :
            (dark ? 1.125 : 1.0299999713897705);
        float saturation = clear ? 1.059999942779541 :
            (dark ? 1.2999999523162842 : 1.2000000476837158);
        float tone = mix(black,white,value);
        if (!clear && !dark) tone = .4 + value*(.627-.035*value);
        if (!clear && !dark && u_headroom > 1.)
            tone = mix(tone,.4+.63*value,hdrAmount());
        if (!clear && dark) tone = .125 + value*(.97+(limit-.97)*value);
        color = (color-vec3(value))*saturation + tone;
        float fill = clear ? 0. : u_face.x;
        color = mix(color,vec3(u_face.w),fill);
        if (!clear && !dark) color = .4 + (color-.4)*limit;
        color = clamp(color,0.,faceWhite());
    }
    if (u_material.w > 0.) {
        vec4 inputColor = vec4(color,1.);
        vec3 tinted = clamp(vec3(dot(u_tintRed,inputColor),
            dot(u_tintGreen,inputColor),dot(u_tintBlue,inputColor)),0.,1.);
        color = mix(color,tinted,u_material.w);
    }
    return color;
}
vec3 gradeFace(vec3 color) { return gradeFaceAt(color,u_face.z); }
vec3 shadeInnerRing(vec3 color, float d, vec2 normal, float depth) {
    float opacity = u_face.y;
    return opacity > 0. ? color*(1.-opacity*ringShadow(d,normal,depth)) : color;
}
vec3 gradePressed(vec3 color) {
    if (u_state.x > 0.) {
        vec3 pressed = vec3(dot(color,vec3(1.1575,-0.1431,-0.0144)),
            dot(color,vec3(-0.0425,1.0570,-0.0145)),
            dot(color,vec3(-0.0426,-0.1430,1.1856))) + 0.05;
        color = mix(color,clamp(pressed,0.,1.),u_state.x * 0.9);
    }
    return color;
}
bool selectionLens() {
    return u_material.x > 2.5 && u_material.x < 3.5 &&
           (abs(u_material.z-3.) < .5 || abs(u_material.z-5.) < .5);
}

bool sliderLens() {
    return u_material.x > 2.5 && u_material.x < 3.5 && abs(u_material.z-9.) < .5;
}

bool rimmedLens() {
    return selectionLens() || (sliderLens() && u_material.y < .5);
}

float faceShade() {
    return sliderLens() ? .025*clamp(u_finish.y/.6,0.,1.) : 0.;
}

vec4 exteriorRim(float d, vec2 normal, float aa, float coverage, vec2 local) {
    if (u_material.x > 1.5 && u_material.x < 3.5 &&
        u_finish.y > 0. && d > -0.5*aa) {
        float facing = clamp((abs(normal.x)-0.258819)/0.741181,0.,1.);
        float side = facing/(1.+0.5*(1.-facing));
        if (rimmedLens()) side = max(side,.45);
        float outerCoverage = clamp(0.5-(d-0.533333)/aa,0.,1.);
        float strength = u_material.x > 2.5 ? (rimmedLens() && sliderLens() ? .23 : .46) : .3;
        return vec4(0.,0.,0.,clamp(side*u_finish.y*strength,0.,1.)
                             *max(outerCoverage-coverage,0.));
    }
    if (u_material.x > .5 && u_material.x < 1.5 &&
        u_finish.y > 0. && d > -0.5*aa) {
        bool dark = u_material.y > .5;
        float spread = dark ? 0.2588190451 : -0.2756373558;
        float facing = clamp((abs(normal.x)-spread)/(1.-spread),0.,1.);
        float side = facing/(1.+0.5*(1.-facing));
        float size = clamp((min(u_extent.x,u_extent.y)-64.)/40.,0.,1.);
        float width = 0.46 + (dark ? 0.07*size : 0.);
        float hdr = dark ? 0. : hdrAmount();
        width += .04*hdr*abs(normal.x);
        float line = max(clamp(0.5-(d-width)/aa,0.,1.)-coverage,0.);
        if (dark) {
            return vec4(0.,0.,0.,
                clamp(side*u_finish.y*(0.6+0.15*size),0.,1.)*line);
        }
        side = max(side, 0.13);
        side *= mix(1.,mix(2./3.,1.,abs(normal.x)),hdr);
        vec3 lowered = max(readScene(scenePoint(local))
                           -0.3*side*u_finish.y,0.);
        return vec4(lowered*line,line);
    }
    return vec4(0.);
}
vec3 spectralWeight(float t) {
    return vec3(clamp(t,0.,1.), max(1.-abs(t),0.), clamp(-t,0.,1.));
}

vec3 spectralScene(vec2 p, vec2 spread) {
    int count = int(clamp(ceil(length(spread)*1.1667),7.,20.));
    vec2 across = vec2(-spread.y,spread.x)*.0907;
    vec3 sum = vec3(0.);
    vec3 total = vec3(0.);
    for (int i = 0; i < 20; i++) {
        if (i >= count) break;
        float t = ((float(i)+.5)/float(count)*2.-1.)*1.1667;
        vec3 w = spectralWeight(t);
        vec2 q = p+spread*t;
        sum += (readScene(q-across)+readScene(q+across))*(.5*w);
        total += w;
    }
    return sum/max(total,vec3(.0001));
}

vec3 sampleGlass(vec2 samplePoint, vec2 dx, vec2 dy, vec2 direction,
                 float profile) {
    if (u_optics.w > 0.001 && profile > 0.001) {
        vec2 spread = mat2(u_transform.x,u_transform.z,u_transform.y,u_transform.w)
                    * (direction*(u_derived[0].z*profile));
        if (dot(spread,spread) >= .04) return spectralScene(samplePoint,spread);
    }
    return filteredScene(samplePoint,dx,dy);
}

vec3 readAlongEdge(vec2 center, vec2 tangent, vec2 normal, float across) {
    vec3 sum = vec3(0.);
    float total = 0.;
    for (int i = -4; i <= 4; i++) {
        float x = float(i) * .25;
        float w = exp(-2.*x*x);
        float side = mod(float(i + 4), 2.) * 2. - 1.;
        sum += readScene(center + tangent*x + normal*(side*across)) * w;
        total += w;
    }
    return sum / total;
}

float edgeWindow() {
    return clamp(.15*min(u_extent.x,u_extent.y), 3., 12.);
}

vec3 reflectGlass(vec3 color, vec2 local, vec2 normal, float d, float depth) {
    if (depth < u_derived[3].x) {
        float rimWidth = u_derived[2].x;
        mat2 toScene = mat2(u_transform.x,u_transform.z,u_transform.y,u_transform.w)*u_geometry.y;
        vec2 sceneBoundary = scenePoint(local-normal*d);
        vec2 sceneNormal = toScene*normal;
        vec2 sceneTangent = toScene*vec2(-normal.y,normal.x);
        float reach = u_geometry.z;
        float edge = max(1.-depth/rimWidth,0.);
        float rim = edge*sqrt(edge);
        vec2 tap = sceneBoundary+sceneNormal*(1.+depth*reach/12.);
        vec3 reflected = readAlongEdge(tap, sceneTangent*edgeWindow(),
            sceneNormal, max(1.5,u_derived[2].z));
        color = radiance(color,reflected,u_finish.z*rim);
    }
    return color;
}

vec3 mirrorSurroundings(vec3 color, vec2 local, vec2 normal, float depth) {
    if (u_material.x < .5 || u_material.x > 1.5 || depth >= 1.) return color;
    float len = length(normal);
    if (len < 0.0001) return color;
    vec2 n = normal/len;
    float reach = max(16.,0.25*min(min(u_extent.x,u_extent.y),150.)) - 4.;
    mat2 toScene = mat2(u_transform.x,u_transform.z,u_transform.y,u_transform.w)*u_geometry.y;
    vec3 outside = readAlongEdge(scenePoint(local + n*reach),
        toScene*vec2(-n.y,n.x)*edgeWindow(), toScene*n, 3.);
    outside = gradeFaceAt(gradeInput(outside),u_material.y > .5 ? .6 : 1.);
    return mix(color,outside,0.6*(1.-depth)*min(len,1.)*u_finish.y);
}
float lensRimScale() { return max(min(u_extent.x,u_extent.y)/70.,.7); }

// The held lens's glint at full rim strength, as a share of the way to white:
// a core and a tail, lighting the top and bottom of the contour.
float lensGlint(vec2 normal, float depth) {
    float rimScale = lensRimScale();
    float core = .14*exp(-max(depth-.5*rimScale,0.)/(.45*rimScale));
    float tail = .04*exp(-depth/(2.*rimScale));
    return (core+tail)*normal.y*normal.y;
}

vec3 lightGlass(vec3 color, vec2 normal, float depth, float aa, float lensRim) {
    bool lensFace = u_material.x > 2.5 && u_material.x < 3.5;
    if (depth < (u_material.x > .5 ? 8. : 1.) + aa) {
        float light;
        float edge = 0.;
        if (u_material.x > .5 && u_material.x < 1.5) {
            light = highlight(-normal.y,depth,8.,0.593419,11.333333,1.,aa);
            float lobe = clamp((abs(normal.y)-0.130526)/0.869474,0.,1.);
            edge = 0.18*lobe*clamp(1.-depth/1.31,0.,1.);
        } else if (u_material.x > .5) {
            float sharp = highlight(-normal.y,depth,1.,0.130526,0.,0.75,aa);
            float diffuse = highlight(-normal.y,depth,8.,0.593419,11.333333,1.,aa);
            light = sharp + diffuse;
        } else {
            light = highlight(dot(normal,vec2(-0.70710678,-0.70710678)),depth,1.,0.,0.,0.7,aa);
        }
        if (light*u_finish.y > 0.) color = vibrantHighlight(color,light*u_finish.y);
        color = clamp(color+edge*u_finish.y,0.,faceWhite());
    }
    if (lensFace) {
        float faceScale = min(u_extent.x,u_extent.y)/70.;
        if (rimmedLens()) {
            color *= 1.-faceShade()*smoothstep(.5*faceScale,10.*faceScale,depth);
        } else {
            float shadeDepth = 16.*faceScale;
            float top = max(-normal.y,0.);
            float inner = smoothstep(1.*faceScale,5.*faceScale,depth)
                * (1.-smoothstep(5.*faceScale,shadeDepth,depth));
            color *= 1.-.12*u_finish.y*top*inner;
        }
        if (lensRim > 0. && depth < 6.*lensRimScale() + aa) {
            color += (1.-color)*(lensGlint(normal,depth)*lensRim);
        }
    }
    return color;
}

vec3 extendedToLinear(vec3 color) {
    return mix(color/12.92, pow((color+.055)/1.055,vec3(2.4)),
               step(vec3(.04045),color));
}

vec3 linearToExtended(vec3 linear) {
    return mix(12.92*linear,1.055*pow(linear,vec3(1./2.4))-.055,
               step(vec3(.0031308),linear));
}

// Linear radiance above page white at the peak of a held lens's glint.
const float lensHdrGlint = .5;
// Luma from which the HDR glint fades in: below it the SDR glint already
// shows against the face, so the glint adds nothing above white.
const float lensHdrGlintFrom = .75;

vec3 hdrLensRim(vec3 color, vec2 normal, float depth, float lensRim) {
    if (u_headroom <= 1. || lensRim <= 0. || depth >= 6.*lensRimScale())
        return color;
    float luma = dot(min(color,vec3(1.)),vec3(.2126,.7152,.0722));
    float radiance = lensHdrGlint*lensGlint(normal,depth)/.18
        *lensRim*hdrAmount()*smoothstep(lensHdrGlintFrom,1.,luma);
    if (radiance <= 0.) return color;
    vec3 linear = min(extendedToLinear(color)+radiance,vec3(u_headroom));
    return linearToExtended(linear);
}

vec3 hdrRim(vec3 color, vec2 normal, float depth) {
    if (u_headroom <= 1. || u_material.x < .5 || u_material.x > 2.5
        || depth >= 1. || u_finish.y <= 0.) return color;
    bool clear = u_material.x > 1.5;
    bool dark = u_material.y > .5;
    if (dark && !clear) return color;
    float n2 = normal.y*normal.y;
    float n4 = n2*n2;
    float n8 = n4*n4;
    float n32 = n8*n8*n8*n8;
    float band = 1.-smoothstep(.5,1.,depth);
    float radiance;
    if (dark) {
        radiance = .15*n32*(1.-smoothstep(.2,.6,depth));
    } else if (clear) {
        radiance = .025*n8*band;
    } else {
        radiance = (.01+.09*n2+.12*n32)*band;
    }
    radiance *= hdrAmount()*clamp(u_finish.y,0.,1.);
    vec3 linear = min(extendedToLinear(color)+radiance,vec3(u_headroom));
    return linearToExtended(linear);
}

void shadeGlass() {
    vec2 screen = FlutterFragCoord().xy;
    float det = u_transform.x*u_transform.w - u_transform.y*u_transform.z;
    if (abs(det) < 0.00001) {
        frag_color = vec4(0.);
        return;
    }
    mat2 inv = mat2(u_transform.w,-u_transform.z,-u_transform.y,u_transform.x)/det;
    vec2 local = inv * (screen-u_origin) / u_geometry.y;
    vec4 field = shape(local);
    float d = field.x;
    vec2 normal = field.yz;
    float aa = u_derived[3].y;
    float depth = max(-d,0.);
    float t = clamp(1.+d*u_derived[0].x,0.,1.);
    float profile = 1.-sqrt(max(1.-t*t,0.));
    float displacement = u_derived[0].y;
    vec2 direction = vec2(0.);
    vec2 offset = vec2(0.);
    if (profile > 0.) {
        vec2 centered = (local-u_extent*0.5)*vec2(1.,u_derived[3].z);
        vec2 radial = centered/max(length(centered),0.0001);
        direction = mix(normal,radial,u_finish.w);
        direction = direction/max(length(direction),0.0001)*min(field.w,1.);
        offset = direction*displacement*profile;
    }
    vec2 underlayOffset = vec2(0.);
    bool underlay = u_material.x > 2.5 && u_material.x < 3.5 &&
                    u_material.z < 8.5 && u_shapeD.w > 0.;
    if (underlay) {
        float underlayT = clamp(1.-(depth+length(offset))/36.,0.,1.);
        float underlayProfile = 1.-sqrt(max(1.-underlayT*underlayT,0.));
        underlayOffset = normal*u_shapeD.w*underlayProfile;
    }
    vec2 samplePoint = scenePoint(local+underlayOffset-offset);
    vec2 dx = vec2(1., 0.);
    vec2 dy = vec2(0., 1.);
    #if defined(IMPELLER_GRAPHICS_BACKEND)
    dx = dFdx(samplePoint);
    dy = dFdy(samplePoint);
    aa = max(fwidth(d), 0.0001);
    #endif
    float lensEnd = (u_derived[0].y > 0. || u_optics.w > 0.001)
        ? 1./u_derived[0].x : 0.;
    float interiorEnd = max(lensEnd, u_derived[3].x);
    interiorEnd = max(interiorEnd, (u_material.x > .5 ? 8. : 1.) + aa);
    if (u_material.x > 2.5 && u_material.x < 3.5) {
        if (underlay) interiorEnd = max(interiorEnd, 36.);
        interiorEnd = max(interiorEnd, 16.*min(u_extent.x,u_extent.y)/70.);
    }
    bool lens = u_material.x > 2.5 && u_material.x < 3.5;
    if (depth > interiorEnd + aa) {
        vec3 face = fillGlass(readScene(scenePoint(local)),local,vec2(0.),normal,d,aa);
        vec3 aboveWhite = lens ? max(face-1.,vec3(0.)) : vec3(0.);
        face = gradeFace(gradeInput(face));
        if (u_face.y > 0.) face = shadeInnerRing(face,d,normal,depth);
        if (rimmedLens()) face *= 1.-faceShade();
        face = bleedGlass(face,local,d,aa);
        face = gradePressed(face) + aboveWhite;
        frag_color = completeFill(
            vec4(face, 1.) * clamp(1.-u_state.z,0.,1.), screen);
        return;
    }
    float coverage = clamp(0.5-d/aa,0.,1.);
    vec4 rim = exteriorRim(d,normal,aa,coverage,local);
    float presence = clamp(1.-u_state.z,0.,1.);
    if (coverage < 0.001) {
        frag_color = rim*presence;
        if (d < 2.*aa) frag_color = completeFill(frag_color, screen);
        return;
    }
    float lensRim = lens ? u_state.w : 0.;
    vec3 color = sampleGlass(samplePoint,dx,dy,direction,profile);
    color = fillGlass(color,local,underlayOffset-offset,normal,d,aa);
    // A lens keeps what it sees above page white, such as the HDR rim of the
    // bar beneath it, which the grading below clamps away.
    vec3 aboveWhite = lens ? max(color-1.,vec3(0.)) : vec3(0.);
    color = gradeInput(color);
    color = reflectGlass(color,local,normal,d,depth);
    color = gradeFace(color);
    if (u_face.y > 0.) color = shadeInnerRing(color,d,normal,depth);
    color = mirrorSurroundings(color,local,normal,depth);
    color = lightGlass(color,normal,depth,aa,lensRim);
    color = bleedGlass(color,local,d,aa);
    color = gradePressed(color) + aboveWhite;
    color = hdrRim(color,normal,depth);
    color = hdrLensRim(color,normal,depth,lensRim);
    frag_color = completeFill(
        vec4(color*coverage+rim.rgb,coverage+rim.a)*presence, screen);
}
