shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Sombra de contato barata para personagens e itens.

uniform float strength = 0.55;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = smoothstep(1.0, 0.25, r) * strength;
	ALBEDO = vec3(0.02, 0.01, 0.05);
	ALPHA = a;
}
