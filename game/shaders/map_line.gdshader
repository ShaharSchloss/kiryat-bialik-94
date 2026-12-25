shader_type canvas_item;
// Streets of the big map: ribbons in map metres that never get thinner on the
// screen than `least` pixels, with soft edges. UV is the way to the ribbon's
// side, COLOR.r its half width in sixteenths of a metre, COLOR.g which side.
uniform float metre = 1.0; // metres in one pixel
uniform float least = 1.0; // pixels, half width
uniform float rim = 0.0; // pixels wider all round, for the dark line under a street
uniform vec4 tint : source_color = vec4(1.0);
varying float across;
varying float half_px;

void vertex() {
	half_px = max(COLOR.r * 16.0 / metre, least) + rim;
	across = (COLOR.g * 2.0 - 1.0) * (half_px + 0.75);
	VERTEX += UV * (half_px + 0.75) * metre;
}

void fragment() {
	COLOR = vec4(tint.rgb, tint.a * clamp(half_px + 0.5 - abs(across), 0.0, 1.0));
}
