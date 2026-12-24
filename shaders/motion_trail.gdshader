shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * smoothstep(0.0, 0.28, min(UV.y, 1.0 - UV.y));
}
