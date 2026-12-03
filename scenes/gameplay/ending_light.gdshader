shader_type canvas_item;
render_mode unshaded;

uniform vec4 light_color : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform float light_strength : hint_range(0.0, 1.0) = 0.15;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	// Center remains visible; edges and lower text area darken smoothly.
	vec2 centered = (UV - vec2(0.5, 0.44)) * vec2(1.0, 0.90);
	float vignette = smoothstep(0.23, 0.69, length(centered)) * vignette_strength;
	float lower = smoothstep(0.50, 0.98, UV.y) * 0.82;
	float shade = 1.0 - (1.0 - vignette) * (1.0 - lower);
	vec2 light_delta = (UV - vec2(0.68, 0.20)) * vec2(1.0, 0.85);
	float glow = exp(-dot(light_delta, light_delta) * 8.0) * light_strength;
	// A single transparent overlay composites colored light, then black shade.
	float alpha = shade + (1.0 - shade) * glow;
	vec3 rgb = light_color.rgb * glow * (1.0 - shade) / max(alpha, 0.001);
	COLOR = vec4(rgb, alpha);
}
