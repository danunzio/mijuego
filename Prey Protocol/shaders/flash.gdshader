shader_type canvas_item;

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	// En canvas_item, el COLOR de entrada del fragment ya incluye la textura
	// multiplicada por el modulate. Volver a multiplicar por texture(TEXTURE, UV)
	// elevaba el sprite al cuadrado y aplastaba los medios tonos. Acá sólo se
	// mezcla el flash de daño sobre el color ya resuelto.
	COLOR = vec4(mix(COLOR.rgb, flash_color.rgb, flash), COLOR.a);
}
