shader_type spatial;
// Arena floor: panelled deck with seams and grain, a light pool in the middle and
// a darker edge, plus mint guide stripes every fourth panel.
uniform vec3 c_tile_a : source_color = vec3(0.33, 0.39, 0.46);
uniform vec3 c_tile_b : source_color = vec3(0.27, 0.33, 0.40);
uniform vec3 c_seam : source_color = vec3(0.07, 0.10, 0.15);
uniform vec3 c_glow : source_color = vec3(0.16, 0.62, 0.55);
uniform float tiles = 14.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV * tiles;
	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	float checker = mod(cell.x + cell.y, 2.0);
	vec3 col = mix(c_tile_a, c_tile_b, checker);
	col *= 0.94 + hash(cell) * 0.10;
	// seams between panels
	float seam = smoothstep(0.0, 0.025, f.x) * smoothstep(0.0, 0.025, 1.0 - f.x)
		* smoothstep(0.0, 0.025, f.y) * smoothstep(0.0, 0.025, 1.0 - f.y);
	col = mix(c_seam, col, seam);
	// light pool in the middle, darker toward the walls
	float d = clamp(length(UV - vec2(0.5)) * 1.9, 0.0, 1.0);
	col *= mix(1.02, 0.42, smoothstep(0.05, 1.0, d));
	// mint guide stripes every fourth panel
	float sx = step(0.97, fract(uv.x * 0.125));
	float sy = step(0.97, fract(uv.y * 0.125));
	col = mix(col, c_glow, clamp(sx + sy, 0.0, 1.0) * 0.16 * (1.0 - d * 0.5));
	ALBEDO = col;
	ROUGHNESS = 0.88;
	METALLIC = 0.0;
}
