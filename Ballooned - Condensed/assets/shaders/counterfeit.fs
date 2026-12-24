#if defined(VERTEX) || __VERSION__ > 100 || defined(GL_FRAGMENT_PRECISION_HIGH)
	#define MY_HIGHP_OR_MEDIUMP highp
#else
	#define MY_HIGHP_OR_MEDIUMP mediump
#endif

// Sent by the game: .r follows card tilt/time, .g is real time
extern MY_HIGHP_OR_MEDIUMP vec2 counterfeit;
extern MY_HIGHP_OR_MEDIUMP number dissolve;
extern MY_HIGHP_OR_MEDIUMP number time;
extern MY_HIGHP_OR_MEDIUMP vec4 texture_details;
extern MY_HIGHP_OR_MEDIUMP vec2 image_details;
extern bool shadow;
extern MY_HIGHP_OR_MEDIUMP vec4 burn_colour_1;
extern MY_HIGHP_OR_MEDIUMP vec4 burn_colour_2;

// Standard Balatro dissolve/burn handling. Leave this alone, every edition needs it.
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

// ---------------------------------------------------------------
// The Counterfeit look: banknote green with drifting gold sheen
// ---------------------------------------------------------------
vec4 effect( vec4 colour, Image texture, vec2 texture_coords, vec2 screen_coords )
{
    vec4 tex = Texel(texture, texture_coords);
    vec2 uv = (((texture_coords)*(image_details)) - texture_details.xy*texture_details.ba)/texture_details.ba;

    // Two sets of diagonal bands that slide as the card tilts
    number band1 = sin((uv.x + uv.y) * 14. - counterfeit.r * 6.);
    number band2 = sin((uv.x - uv.y) * 22. + counterfeit.r * 4. + 1.3);
    number sheen1 = max(min(2.*band1 - 1., 1.), 0.);
    number sheen2 = max(min(2.*band2 - 1.2, 1.), 0.);

    // Fine concentric ripples, like the lines printed on a banknote
    number ripple = 0.5 + 0.5*sin(length(uv - vec2(0.5)) * 70. - counterfeit.g * 1.5);
    ripple = ripple * ripple;

    number intensity = clamp(0.6*(sheen1 + sheen2) + 0.25*ripple, 0., 1.);

    vec3 green = vec3(0.30, 0.85, 0.50);
    vec3 gold  = vec3(1.00, 0.85, 0.35);
    vec3 tint  = mix(green, gold, clamp(0.8*sheen1 + 0.4*sheen2, 0., 1.));

    // Keep some of the card art so details still show through
    vec3 base = tex.rgb * 0.5 + vec3(0.12, 0.28, 0.14);
    tex.rgb = base + tint * intensity * 0.6;

    // Editions are drawn as an overlay, so alpha decides how strong it looks.
    // Raise 0.25 for a heavier green wash, lower it for a subtler one.
    tex.a = min(tex.a, 0.25 + 0.5*intensity);

    return dissolve_mask(tex*colour, texture_coords, uv);
}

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
