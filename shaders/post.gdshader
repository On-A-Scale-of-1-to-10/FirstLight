shader_type canvas_item;
// Final stylizing pass over the whole 480x270 frame:
// ordered (Bayer) dither + posterize, violet-lifted shadows, vignette.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float levels = 14.0;
uniform float vignette = 0.5;

float bayer2(vec2 a) { a = floor(a); return fract(a.x * 0.5 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	// shadows lean violet, highlights lean warm (Children-of-Morta-ish grade)
	c += mix(vec3(0.025, 0.0, 0.045), vec3(0.02, 0.01, -0.01), smoothstep(0.2, 0.8, lum));
	float d = bayer4(FRAGCOORD.xy) - 0.5;
	c = floor(c * levels + d + 0.5) / levels;
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - dot(q, q) * vignette;
	COLOR = vec4(c, 1.0);
}
