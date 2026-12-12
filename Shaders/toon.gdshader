shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_back;
// Material cel-shading compartilhado por todos os modelos procedurais.
// Cor por vértice (COLOR) + intensidade de emissão codificada em UV.x.

uniform float rim_strength = 0.16;
uniform float rim_power = 3.0;
uniform float specular_amount = 0.25;

varying float v_emit;

void vertex() {
	v_emit = UV.x;
}

void fragment() {
	vec3 base = COLOR.rgb;
	ALBEDO = base;
	ROUGHNESS = 0.55;
	SPECULAR = specular_amount;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	EMISSION = base * v_emit * 1.8 + base * rim * rim_strength * clamp(1.0 - v_emit, 0.0, 1.0);
}
