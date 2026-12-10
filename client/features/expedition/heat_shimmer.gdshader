shader_type canvas_item;
// Expedition desert heat shimmer — mobile-safe banded tint (no screen texture sample).
// Shared look with outpost haze; tuned warmer for canyon runs.

uniform vec4 haze_color : source_color = vec4(1.0, 0.72, 0.35, 0.09);
uniform float speed : hint_range(0.1, 4.0) = 1.35;
uniform float bands : hint_range(4.0, 64.0) = 28.0;
uniform float edge_fade : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	float wave_y = sin(UV.y * bands + TIME * speed) * 0.5 + 0.5;
	float wave_x = sin(UV.x * bands * 0.4 - TIME * speed * 0.8) * 0.5 + 0.5;
	float shimmer = mix(0.15, 1.0, wave_y * wave_x);
	float edge = smoothstep(0.0, edge_fade, UV.y) * smoothstep(0.0, edge_fade, 1.0 - UV.y);
	COLOR = vec4(haze_color.rgb, haze_color.a * shimmer * edge);
}
