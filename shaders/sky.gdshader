shader_type canvas_item;
// Painterly purple sunrise. progress: 0 = deep night, 0.5 = violet dawn,
// 1.0 = sun clearing the horizon, 1.5 = soft golden morning.

uniform float progress = 0.0;
uniform float horizon = 0.7;      // UV.y of the horizon inside this rect
uniform float sun_x = 0.7;
uniform vec2 px_size = vec2(480.0, 270.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
	           mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 pix = floor(UV * px_size);
	vec2 uv = (pix + 0.5) / px_size;           // pixel-snapped UV
	float p = progress;

	vec3 top_n = vec3(0.04, 0.03, 0.12), mid_n = vec3(0.09, 0.06, 0.22), hor_n = vec3(0.20, 0.11, 0.32);
	vec3 top_d = vec3(0.13, 0.08, 0.32), mid_d = vec3(0.42, 0.20, 0.52), hor_d = vec3(0.93, 0.47, 0.52);
	vec3 top_m = vec3(0.27, 0.21, 0.52), mid_m = vec3(0.74, 0.42, 0.64), hor_m = vec3(1.00, 0.76, 0.56);
	vec3 top_g = vec3(0.40, 0.42, 0.68), mid_g = vec3(0.86, 0.62, 0.70), hor_g = vec3(1.00, 0.86, 0.66);

	float a = smoothstep(0.0, 0.6, p);
	float b = smoothstep(0.45, 1.1, p);
	float c = smoothstep(1.05, 1.5, p);
	vec3 top = mix(mix(mix(top_n, top_d, a), top_m, b), top_g, c);
	vec3 mid = mix(mix(mix(mid_n, mid_d, a), mid_m, b), mid_g, c);
	vec3 hor = mix(mix(mix(hor_n, hor_d, a), hor_m, b), hor_g, c);

	float y = clamp(uv.y / horizon, 0.0, 1.0);
	// stepped gradient bands = painted look
	float yb = floor(y * 22.0) / 22.0;
	vec3 col = mix(mix(top, mid, smoothstep(0.0, 0.6, yb)), hor, smoothstep(0.55, 1.0, yb));

	// sun
	float aspect = px_size.x / px_size.y;
	vec2 sp = vec2(sun_x, horizon + 0.10 - p * 0.32);
	vec2 d = (uv - sp) * vec2(aspect, 1.0);
	float r = length(d);
	float vis = smoothstep(0.15, 0.6, p);
	col += vec3(1.0, 0.55, 0.45) * exp(-r * 6.0) * 0.55 * vis;
	col += vec3(1.0, 0.75, 0.55) * exp(-r * 22.0) * 0.5 * vis;
	col = mix(col, vec3(1.0, 0.95, 0.78), step(r, 0.05) * vis);

	// long cloud streaks lit from below
	float cn = noise(vec2(uv.x * 5.0 + TIME * 0.006, uv.y * 26.0)) * 0.7
	         + noise(vec2(uv.x * 13.0 - TIME * 0.004, uv.y * 40.0)) * 0.3;
	float band = smoothstep(0.12, 0.35, y) * (1.0 - smoothstep(0.82, 0.97, y));
	float cloud = step(0.6, cn) * band;
	float lit = step(0.66, cn) * band;
	vec3 cloud_dark = mix(vec3(0.10, 0.07, 0.22), vec3(0.45, 0.24, 0.50), a);
	vec3 cloud_lit = mix(vec3(0.20, 0.12, 0.32), vec3(1.0, 0.58, 0.62), b);
	col = mix(col, cloud_dark, cloud * 0.75);
	col = mix(col, cloud_lit, lit * 0.8 * (0.4 + 0.6 * a));

	// stars
	float star = step(0.996, hash(pix)) * (1.0 - smoothstep(0.05, 0.55, p)) * (1.0 - y);
	star *= 0.6 + 0.4 * sin(TIME * 2.0 + hash(pix + 3.0) * 30.0);
	col += vec3(star);

	COLOR = vec4(col, 1.0);
}
