shader_type canvas_item;
// Fades the kiwi toward cream as it loses weight. Dark outlines stay dark, so
// the shape still reads.

uniform float paleness : hint_range(0.0, 1.0) = 0.0;
uniform vec3 cream : source_color = vec3(0.95, 0.90, 0.80);

void fragment() {
	float light = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(COLOR.rgb, cream, paleness * smoothstep(0.12, 0.45, light));
}
