shader_type canvas_item;

uniform float glow_intensity : hint_range(0.0, 2.0) = 1.0;
uniform vec4 glow_color : source_color = vec4(1.0, 0.4, 0.8, 1.0);
uniform float pulse_speed : hint_range(0.0, 10.0) = 2.0;

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	vec2 offset = vec2(0.0);
	
	float pulse = sin(TIME * pulse_speed) * 0.5 + 0.5;
	float glow = glow_intensity * (0.8 + 0.4 * pulse);
	
	// Outer glow from edges
	vec2 edge_offset = vec2(0.01, 0.0);
	float edge_r = texture(TEXTURE, UV + edge_offset).r +
				   texture(TEXTURE, UV - edge_offset).r +
				   texture(TEXTURE, UV + edge_offset.yx).r +
				   texture(TEXTURE, UV - edge_offset.yx).r;
	edge_r = clamp(edge_r * 0.5, 0.0, 1.0);
	
	vec4 final_color = mix(color, glow_color * edge_r, glow * edge_r);
	final_color.a = color.a;
	COLOR = final_color;
}
