shader_type canvas_item;
uniform vec4 color : source_color = vec4(0.5,0.5,0.5,1.0);
uniform float slant = 0.0;
uniform float amount = 200.0;
uniform vec2 near_size = vec2(16.0,16.0);
uniform vec2 far_size = vec2(8.0,8.0);
uniform float near_transparency = 1.0;
uniform float far_transparency = 1.0;
uniform float speed = 1.0;

//not working in game. may need to do a random noise approch
//or use a texture and scroll it
//or use a seamless animation
//or check out particals


void fragment() {
	vec2 uv = vec2(.0);
	float remainder = mod(SCREEN_UV.x - SCREEN_UV.y * slant, 1.0 / amount);
	uv.x = (SCREEN_UV.x - SCREEN_UV.y * slant) - remainder;
	vec2 random = vec2(0.0,0.0);
	random.x = fract(sin(uv.x));
	uv.y = fract((SCREEN_UV.y + random.x));
	random.y = fract(sin(uv.y));
	
	float transparency = far_transparency + (near_transparency - far_transparency) * random.x;
	vec2 size = (far_size + (near_size - far_size) * random) * SCREEN_PIXEL_SIZE;

	COLOR = mix(
		COLOR, color, 
		step(
			1.0 - size.x, 
			fract(uv.y - TIME * (speed * random.x))) * transparency * step(remainder * amount, size.y)
		);

}

//void light() {
//	// Called for every pixel for every light affecting the CanvasItem.
//	// Uncomment to replace the default light processing function with this one.
//}
