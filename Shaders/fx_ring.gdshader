shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Anel/disco/arco procedural para explosões, telegráficos, zonas e cortes.
// mode: 0 = anel em expansão, 1 = disco de zona, 2 = arco de corte, 3 = telegrafo (preenchimento + borda)

uniform vec4 color : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float progress = 0.0;
uniform float thickness = 0.12;
uniform float intensity = 1.6;
uniform float fade = 1.0;
uniform int mode = 0;
uniform float arc = 1.2;
uniform float time_offset = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = 0.0;
	if (mode == 0) {
		float radius = progress;
		float d = abs(r - radius);
		a = smoothstep(thickness, 0.0, d);
		a += smoothstep(radius, 0.0, r) * 0.18 * (1.0 - progress);
		a *= (1.0 - progress * 0.85);
	} else if (mode == 1) {
		float edge = smoothstep(0.86, 0.97, r) * smoothstep(1.0, 0.97, r);
		float inner = smoothstep(1.0, 0.0, r) * 0.22;
		float ang = atan(p.y, p.x);
		float swirl = 0.5 + 0.5 * sin(ang * 6.0 + TIME * 2.5 + time_offset - r * 8.0);
		float rings = smoothstep(0.04, 0.0, abs(fract(r * 3.0 - TIME * 0.6) - 0.5) - 0.42);
		a = edge * 1.2 + inner + swirl * 0.12 * step(r, 1.0) + rings * 0.18 * step(r, 0.95);
	} else if (mode == 2) {
		float ang = atan(p.x, p.y);
		float half_arc = arc * 0.5;
		float sweep = mix(-half_arc, half_arc, clamp(progress * 1.6, 0.0, 1.0));
		float inside_arc = step(-half_arc, ang) * step(ang, sweep);
		float band = smoothstep(0.55, 0.85, r) * smoothstep(1.0, 0.86, r);
		float tail = clamp((ang + half_arc) / max(0.001, sweep + half_arc), 0.0, 1.0);
		a = band * inside_arc * tail * (1.0 - smoothstep(0.55, 1.0, progress));
	} else {
		float edge = smoothstep(0.9, 0.97, r) * smoothstep(1.0, 0.97, r);
		float fill = step(r, progress) * 0.32 + smoothstep(progress, progress - 0.04, r) * 0.0;
		float front = smoothstep(0.05, 0.0, abs(r - progress)) * 0.8;
		a = (edge * 1.2 + fill + front) * step(r, 1.0);
	}
	a = clamp(a, 0.0, 1.0) * fade;
	ALBEDO = color.rgb * intensity * a;
	ALPHA = a;
}
