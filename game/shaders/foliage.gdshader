shader_type spatial;
render_mode cull_disabled;
// Leaf and frond cards: cut-out alpha, lit by the normal given to the card on
// both sides, so the crown reads as one volume.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);

varying float up;

void vertex() {
	up = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	// The underside of every bunch is painted dark, the crown has depth.
	ALBEDO = t.rgb * tint * mix(vec3(0.42, 0.50, 0.44), vec3(0.95, 1.0, 0.86), smoothstep(-0.5, 0.8, up));
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
