shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;
// Contorno estilo anime (casca invertida) usado em heróis e chefes.

uniform vec4 outline_color : source_color = vec4(0.05, 0.03, 0.1, 1.0);
uniform float thickness = 0.028;

void vertex() {
	VERTEX += NORMAL * thickness;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
