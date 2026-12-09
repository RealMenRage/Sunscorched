shader_type canvas_item;
// Placeholder heat-haze: banded shimmer tint. No screen sample (mobile-safe).
// Real distortion mesh lands with art pass.

uniform vec4 haze_color : source_color = vec4(1.0, 0.78, 0.42, 0.11);
uniform float speed : hint_range(0.1, 4.0) = 1.15;
uniform float bands : hint_range(4.0, 64.0) = 22.0;

void fragment() {
	float wave_y = sin(UV.y * bands + TIME * speed) * 0.5 + 0.5;
	float wave_x = sin(UV.x * bands * 0.35 - TIME * speed * 0.75) * 0.5 + 0.5;
	float shimmer = mix(0.2, 1.0, wave_y * wave_x);
	COLOR = vec4(haze_color.rgb, haze_color.a * shimmer);
}
