shader_type canvas_item;

uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform vec2 raster_size = vec2(384.0, 256.0);

float bayer(vec2 p) {
	vec2 bits = mod(p, 2.0);
	return 2.0 * mod(bits.x + bits.y, 2.0) + bits.y;
}

void fragment() {
	vec2 p = floor(UV * raster_size);
	vec3 rgb = texture(TEXTURE, (p + 0.5) / raster_size).rgb;
	float pattern = (4.0 * bayer(p) + bayer(floor(p * 0.5))) / 16.0;
	rgb = floor(clamp(rgb, 0.0, 1.0) * 31.0 + pattern) / 31.0;
	float stipple = step(UV.y + (pattern - 0.5) * 0.12, reveal * 1.16 - 0.08);
	COLOR = vec4(mix(vec3(0.11, 0.075, 0.16), rgb, stipple), 1.0);
}
