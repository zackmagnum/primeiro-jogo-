shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Chão da arena: textura HD do bioma em mosaico, variação procedural de cor,
// brilho nas partes claras (lava, runas) e escurecimento fora da área jogável.

uniform sampler2D tile_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint_a : source_color = vec4(1.0);
uniform vec4 tint_b : source_color = vec4(0.85, 0.9, 0.85, 1.0);
uniform vec4 glow_color : source_color = vec4(0.4, 1.0, 0.6, 1.0);
uniform float tile_size = 7.0;
uniform float glow_amount = 0.0;
uniform float tex_emit = 0.0;
uniform vec2 arena_half = vec2(40.0, 28.0);

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	vec3 tex = texture(tile_tex, wp / tile_size).rgb;
	float n = noise(wp * 0.07) * 0.65 + noise(wp * 0.23) * 0.35;
	vec3 tint = mix(tint_a.rgb, tint_b.rgb, n);
	vec3 col = tex * tint;
	float lum = dot(tex, vec3(0.299, 0.587, 0.114));
	vec2 edge = abs(wp) - arena_half;
	float outside = clamp(max(edge.x, edge.y) / 5.0, 0.0, 1.0);
	float pulse = 0.8 + 0.2 * sin(TIME * 1.4 + n * 7.0);
	float patches = smoothstep(0.66, 0.8, noise(wp * 0.11 + vec2(13.0, 7.0)));
	ALBEDO = col * mix(1.0, 0.35, outside);
	EMISSION = (tex * smoothstep(0.5, 0.95, lum) * tex_emit * pulse + glow_color.rgb * patches * glow_amount * pulse) * (1.0 - outside * 0.8);
}
