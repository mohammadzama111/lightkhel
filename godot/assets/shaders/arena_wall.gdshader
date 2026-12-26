shader_type spatial;
// Arena wall: vertical panels with dark seams, a darker plinth at the floor, a
// mint accent line above it, and a soft top-down falloff so the room has depth.
uniform vec3 c_panel : source_color = vec3(0.13, 0.18, 0.28);
uniform vec3 c_panel_b : source_color = vec3(0.10, 0.14, 0.23);
uniform vec3 c_seam : source_color = vec3(0.05, 0.07, 0.11);
uniform vec3 c_plinth : source_color = vec3(0.07, 0.10, 0.16);
uniform vec3 c_accent : source_color = vec3(0.18, 0.68, 0.60);
uniform float panels = 12.0;

void fragment() {
	vec2 uv = UV;
	float idx = floor(uv.x * panels);
	vec2 f = fract(uv * vec2(panels, 1.0));
	vec3 col = mix(c_panel, c_panel_b, mod(idx, 2.0));
	// seam between panels
	float seam = smoothstep(0.0, 0.02, f.x) * smoothstep(0.0, 0.02, 1.0 - f.x);
	col = mix(c_seam, col, seam);
	// plinth at the bottom of the wall
	col = mix(c_plinth, col, smoothstep(0.02, 0.10, uv.y));
	// mint accent line just above the plinth
	float accent = smoothstep(0.105, 0.115, uv.y) * (1.0 - smoothstep(0.125, 0.135, uv.y));
	col = mix(col, c_accent, accent * 0.85);
	// depth: brighter near the top where the ceiling light falls
	col *= mix(0.72, 1.08, smoothstep(0.0, 1.0, uv.y));
	ALBEDO = col;
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
}
