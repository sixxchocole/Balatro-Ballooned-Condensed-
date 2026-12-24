#if defined(VERTEX) || __VERSION__ > 100 || defined(GL_FRAGMENT_PRECISION_HIGH)
	#define MY_HIGHP_OR_MEDIUMP highp
#else
	#define MY_HIGHP_OR_MEDIUMP mediump
#endif

// PROMO: lenticular promo card in royal blue.
// Thin ribs that shift between blue, ice and violet as the card tilts,
// a glossy ribbon of light, and four-point star sparkles.
extern MY_HIGHP_OR_MEDIUMP vec2 promo;
extern MY_HIGHP_OR_MEDIUMP number dissolve;
extern MY_HIGHP_OR_MEDIUMP number time;
extern MY_HIGHP_OR_MEDIUMP vec4 texture_details;
extern MY_HIGHP_OR_MEDIUMP vec2 image_details;
extern bool shadow;
extern MY_HIGHP_OR_MEDIUMP vec4 burn_colour_1;
extern MY_HIGHP_OR_MEDIUMP vec4 burn_colour_2;

float dj_hash(vec2 p)
{
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec4 dissolve_mask(vec4 tex, vec2 texture_coords, vec2 uv);

vec4 effect( vec4 colour, Image texture, vec2 texture_coords, vec2 screen_coords )
{
    vec4 tex = Texel(texture, texture_coords);
    vec2 uv = (((texture_coords)*(image_details)) - texture_details.xy*texture_details.ba)/texture_details.ba;

    float phase = promo.x;
    float t = promo.y;
    float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));

    vec3 royal  = vec3(0.18, 0.44, 0.80);
    vec3 ice    = vec3(0.55, 0.88, 1.00);
    vec3 violet = vec3(0.50, 0.38, 0.95);

    // Lenticular ribs whose colour slides with the tilt
    float ribs = 0.5 + 0.5 * sin(uv.x * 90.0 + phase * 14.0);
    vec3 sheet = mix(royal, ice, ribs);
    float flip = 0.5 + 0.5 * sin(phase * 4.0 + uv.y * 4.0);
    sheet = mix(sheet, violet, smoothstep(0.4, 1.0, flip) * 0.5);
    vec3 col = mix(tex.rgb, tex.rgb * (0.6 + sheet * 0.9), 0.40);
    col += sheet * 0.08;

    // Glossy ribbon of light: a wide soft band with a thin hard core
    float pos = fract(phase * 0.8) * 2.4 - 0.7;
    float dd = (uv.x + uv.y * 0.55) - pos;
    float ribbon = (1.0 - smoothstep(0.0, 0.10, abs(dd))) * 0.55 + (1.0 - smoothstep(0.0, 0.02, abs(dd))) * 0.40;
    col += ice * ribbon * (0.30 + 0.60 * lum);

    // Four-point star sparkles
    vec2 px = uv * texture_details.ba / 6.0;
    vec2 cell = floor(px);
    vec2 fp = fract(px) - 0.5;
    float h = dj_hash(cell);
    float tw = max(0.0, sin(t * 3.0 + h * 30.0));
    float star = max(0.0, 1.0 - 9.0 * abs(fp.x)) * max(0.0, 1.0 - 3.0 * abs(fp.y))
               + max(0.0, 1.0 - 9.0 * abs(fp.y)) * max(0.0, 1.0 - 3.0 * abs(fp.x));
    star *= step(0.90, h) * tw;
    col += vec3(0.85, 0.95, 1.0) * star;

    tex.rgb = clamp(col, 0.0, 1.0);

    return dissolve_mask(tex * colour, texture_coords, uv);
}

vec4 dissolve_mask(vec4 tex, vec2 texture_coords, vec2 uv)
{
    if (dissolve < 0.001) {
        return vec4(shadow ? vec3(0.,0.,0.) : tex.xyz, shadow ? tex.a*0.3: tex.a);
    }

    float adjusted_dissolve = (dissolve*dissolve*(3. - 2.*dissolve))*1.02 - 0.01;

    float t = time * 10.0 + 2003.;
    vec2 floored_uv = (floor((uv*texture_details.ba)))/max(texture_details.b, texture_details.a);
    vec2 uv_scaled_centered = (floored_uv - 0.5) * 2.3 * max(texture_details.b, texture_details.a);

    vec2 field_part1 = uv_scaled_centered + 50.*vec2(sin(-t / 143.6340), cos(-t / 99.4324));
    vec2 field_part2 = uv_scaled_centered + 50.*vec2(cos( t / 53.1532),  cos( t / 61.4532));
    vec2 field_part3 = uv_scaled_centered + 50.*vec2(sin(-t / 87.53218), sin(-t / 49.0000));

    float field = (1.+ (
        cos(length(field_part1) / 19.483) + sin(length(field_part2) / 33.155) * cos(field_part2.y / 15.73) +
        cos(length(field_part3) / 27.193) * sin(field_part3.x / 21.92) ))/2.;
    vec2 borders = vec2(0.2, 0.8);

    float res = (.5 + .5* cos( (adjusted_dissolve) / 82.612 + ( field + -.5 ) *3.14))
    - (floored_uv.x > borders.y ? (floored_uv.x - borders.y)*(5.5*(1.-adjusted_dissolve)) : 0.)
    - (floored_uv.y > borders.y ? (floored_uv.y - borders.y)*(5.5*(1.-adjusted_dissolve)) : 0.)
    - (floored_uv.x < borders.x ? (borders.x - floored_uv.x)*(5.5*(1.-adjusted_dissolve)) : 0.)
    - (floored_uv.y < borders.x ? (borders.x - floored_uv.y)*(5.5*(1.-adjusted_dissolve)) : 0.);

    if (tex.a > 0.01 && burn_colour_1.a > 0.01 && !shadow && res < adjusted_dissolve + 0.8*(0.5-abs(adjusted_dissolve-0.5)) && res > adjusted_dissolve) {
        if (!shadow && res < adjusted_dissolve + 0.5*(0.5-abs(adjusted_dissolve-0.5)) && res > adjusted_dissolve) {
            tex.rgba = burn_colour_1.rgba;
        } else if (burn_colour_2.a > 0.01) {
            tex.rgba = burn_colour_2.rgba;
        }
    }

    return vec4(shadow ? vec3(0.,0.,0.) : tex.xyz, res > adjusted_dissolve ? (shadow ? tex.a*0.3: tex.a) : .0);
}

// Hover / tilt warp: without this block the overlay drifts off the card when it moves
extern MY_HIGHP_OR_MEDIUMP vec2 mouse_screen_pos;
extern MY_HIGHP_OR_MEDIUMP float hovering;
extern MY_HIGHP_OR_MEDIUMP float screen_scale;

#ifdef VERTEX
vec4 position( mat4 transform_projection, vec4 vertex_position )
{
    if (hovering <= 0.){
        return transform_projection * vertex_position;
    }
    float mid_dist = length(vertex_position.xy - 0.5*love_ScreenSize.xy)/length(love_ScreenSize.xy);
    vec2 mouse_offset = (vertex_position.xy - mouse_screen_pos.xy)/screen_scale;
    float scale = 0.2*(-0.03 - 0.3*max(0., 0.3-mid_dist))
                *hovering*(length(mouse_offset)*length(mouse_offset))/(2. -mid_dist);

    return transform_projection * vertex_position + vec4(0,0,0,scale);
}
#endif
