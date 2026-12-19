shader_type spatial;
render_mode specular_disabled;

uniform float matte_roughness : hint_range(0.65, 1.0) = 0.97;
uniform vec4 terrain_tint : source_color = vec4(1.0);
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float snow_cover : hint_range(0.0, 1.0) = 0.0;
uniform vec4 snow_color : source_color = vec4(0.714, 0.745, 0.714, 1.0);

varying float upward;

void vertex() {
	upward = max(0.0, normalize(MODEL_NORMAL_MATRIX * NORMAL).y);
}

void fragment() {
	vec3 ground = COLOR.rgb * terrain_tint.rgb;
	ground *= 1.0 - wetness * 0.23;
	ALBEDO = mix(ground, snow_color.rgb, snow_cover * smoothstep(0.55, 0.94, upward));
	ROUGHNESS = mix(matte_roughness, 0.72, wetness);
}
