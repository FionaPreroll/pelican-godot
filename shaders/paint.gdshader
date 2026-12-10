// Shared material for painted 3D geometry. Lighting is computed here instead of by scene lights.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 pigment : source_color = vec4(1.0);
uniform float grain = 0.0;
uniform float glow = 0.0;
varying vec3 world_pos;
varying float shade;
varying float rim;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Use the normal matrix to preserve normal directions on scaled primitives.
	vec3 normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	shade = dot(normal, normalize(vec3(0.39, 0.86, 0.55)));
	rim = max(0.0, dot(normal, normalize(vec3(-0.67, 0.3, -0.75))));
}

void fragment() {
	// Quantize the interpolated key light into five diffuse bands, then tint toward the warm rim.
	float band = floor(clamp(shade * 0.55 + 0.55, 0.0, 0.999) * 5.0) / 4.0;
	vec3 light = mix(vec3(0.63, 0.58, 0.76), vec3(1.09, 1.02, 0.91), band);
	vec3 ink = pigment.rgb * mix(light, vec3(1.0), glow) + vec3(0.17, 0.085, 0.035) * rim * (1.0 - glow);
	// Hash a grid in world XZ for stable grain across neighboring road triangles.
	vec2 texel = floor(world_pos.xz * 16.0);
	float speck = fract(sin(dot(mod(texel, 256.0), vec2(12.9898, 78.233))) * 43758.5453);
	ink *= 1.0 + (floor(speck * 4.0) / 3.0 - 0.5) * grain;
	// Fragment VERTEX is in view space, so its length gives distance from the camera.
	float mist = smoothstep(13.0, 63.0, length(VERTEX));
	ALBEDO = mix(ink, vec3(0.67, 0.41, 0.53), mist * 0.72);
}
