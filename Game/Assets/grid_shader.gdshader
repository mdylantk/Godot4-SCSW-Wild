//NOTE: this is a test. current issue is lines size increase when zoom out
shader_type canvas_item;
uniform vec2 grid_size = vec2(16.0, 16.0);
uniform float line_width_px = 1.0;
uniform vec4 line_color : source_color = vec4(0.5,0.5,0.5,1.0);
varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
    vec2 coords = world_pos / grid_size;
    vec2 grid = abs(fract(coords - 0.5) - 0.5);
    float line = min(grid.x / fwidth(coords.x), grid.y / fwidth(coords.y));
    float line_mix_value = round(1.0 - smoothstep(1.0, line_width_px, line));
	COLOR = mix(COLOR, line_color, line_mix_value); 
    
}

//void light() {
//	// Called for every pixel for every light affecting the CanvasItem.
//	// Uncomment to replace the default light processing function with this one.
//}
