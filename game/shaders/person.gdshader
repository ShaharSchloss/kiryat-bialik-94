shader_type spatial;
// Everyone shares one painted atlas; each person brings their own colours.
// Vertex colour: r = palette slot, g = extra shade (0.8 = none).

uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 palette[6]; // skin, top, bottom, hair, shoes, bag (as painted, sRGB)

varying vec3 tint;

void vertex() {
	tint = palette[int(COLOR.r * 255.0 + 0.5)] * COLOR.g * 1.25;
}

void fragment() {
	vec4 paint = texture(atlas, UV);
	// Alpha says how much of the person's own colour the paint takes.
	vec3 col = mix(paint.rgb, tint * paint.rgb * 1.25, paint.a);
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2));
	ROUGHNESS = 0.88;
	// A little light of their own, so faces still read in the shade.
	EMISSION = ALBEDO * 0.07;
	SPECULAR = 0.25;
	// Sun from one side still leaves the other side readable.
	RIM = 0.22;
	RIM_TINT = 0.6;
}
