shader_type canvas_item;
render_mode unshaded;

uniform float saturation : hint_range(0.0, 1.5) = 1.0;

void fragment() {
	// COLOR includes the illustration and its CanvasItem modulation.
	vec4 base = COLOR;
	float luminance = dot(base.rgb, vec3(0.2126, 0.7152, 0.0722));
	COLOR = vec4(clamp(mix(vec3(luminance), base.rgb, saturation), 0.0, 1.0), base.a);
}
