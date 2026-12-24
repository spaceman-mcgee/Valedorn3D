shader_type spatial;
render_mode world_vertex_coords, cull_front, unshaded;

uniform float width_m : hint_range(0.0, 0.02, 0.001) = 0.006;
uniform vec4 ink : source_color = vec4(0.16, 0.10, 0.07, 1.0);

void vertex() {
	VERTEX += normalize(NORMAL) * width_m;
}

void fragment() {
	ALBEDO = ink.rgb;
}
