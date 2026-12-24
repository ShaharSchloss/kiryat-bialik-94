shader_type canvas_item;
// Keeps the radar's map inside its round window.
uniform vec2 centre = vec2(0.0);
uniform float radius = 100.0;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	if (distance(at, centre) > radius) {
		discard;
	}
}
