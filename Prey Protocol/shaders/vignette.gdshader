shader_type canvas_item;
render_mode blend_mix;

// Oscurece los bordes de la pantalla para concentrar la lectura en el centro.
// Se aplica en una CanvasLayer por encima del mundo y por debajo del HUD.
uniform float strength : hint_range(0.0, 1.0) = 0.42;
// Permite reutilizar la viñeta para el aviso de vida baja con un tinte rojo.
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float inner : hint_range(0.0, 0.95) = 0.55;
uniform vec2 stretch = vec2(1.18, 1.0);

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * stretch;
	float distance = length(centered) * 1.62;
	float vignette = smoothstep(inner, 1.0, distance);
	COLOR = vec4(tint.rgb, vignette * strength * tint.a);
}
