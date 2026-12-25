shader_type spatial;
render_mode specular_disabled;
// Everyone shares one painted picture; each person brings their own colours.
// Folds and shadows are in the paint, so the light only has to round the body.
// Vertex colour: r = palette slot, g = extra shade (0.8 = none), b = hair roots.

uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 palette[6]; // skin, top, bottom, hair, shoes, bag (as painted, sRGB)

varying vec3 tint;
varying float is_skin;
varying float roots;
varying float shade;

void vertex() {
	int slot = int(COLOR.r * 255.0 + 0.5);
	tint = palette[slot];
	if (slot == 1 || slot == 2 || slot == 5) {  // cloth that has seen some washing
		tint = mix(vec3(dot(tint, vec3(0.30, 0.55, 0.15))), tint, 0.80) * 0.93 + 0.01;
	}
	is_skin = slot == 0 ? 1.0 : 0.0;
	roots = COLOR.b;
	shade = COLOR.g * 1.25;
}

void fragment() {
	vec4 paint = texture(atlas, UV);
	// Alpha says how much of the person's own colour the paint takes.
	vec3 col = mix(paint.rgb, tint * paint.rgb * 1.25, paint.a);
	col = mix(col, palette[3] * 0.55, smoothstep(0.10, 0.95, roots + (paint.g - 0.8) * 0.5 * step(0.02, roots)) * 0.95);
	// Shade on skin turns redder as it deepens; bare skin is kept from glaring at noon.
	col *= mix(vec3(shade), pow(vec3(shade), vec3(0.8, 1.15, 1.3)), is_skin);
	col *= mix(vec3(0.94), vec3(0.92, 0.80, 0.72), is_skin * paint.a);
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2));
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * 0.05;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp((n + 0.18) / 1.18, 0.0, 1.0) * LIGHT_COLOR * ATTENUATION / PI * 0.92;
}
