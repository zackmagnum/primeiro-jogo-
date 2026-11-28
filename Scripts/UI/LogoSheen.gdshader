shader_type canvas_item;
render_mode unshaded;

uniform float sweep : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float center = mix(0.05, 1.24, sweep);
	float diagonal = UV.x + (UV.y - 0.5) * 0.18;
	float highlight = 1.0 - smoothstep(0.0, 0.13, abs(diagonal - center));
	float lettering = step(0.258, UV.x); // Exclui o emblema à esquerda.
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.97, 0.88), highlight * lettering * 0.32 * COLOR.a);
}
