shader_type spatial;
render_mode cull_disabled;
// Leaf and frond cards: cut-out alpha, lit by the normal given to the card on
// both sides, so the crown reads as one volume.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	ALBEDO = t.rgb * vec3(0.72, 0.76, 0.68);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
