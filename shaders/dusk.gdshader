// Procedural sunset backdrop driven by the direction of the view ray.
shader_type sky;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Smoothly interpolate random grid values to make cloud shapes.
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + 1.0), f.x), f.y);
}

void sky() {
	vec3 dir = EYEDIR;
	float elevation = max(dir.y, 0.0);
	vec3 violet = vec3(0.26, 0.20, 0.41);
	vec3 coral = vec3(0.99, 0.57, 0.47);
	vec3 color = mix(coral, violet, smoothstep(0.0, 0.52, elevation));
	// Azimuth and elevation anchor the sky features as the camera orbits.
	vec2 uv = vec2(atan(dir.x, -dir.z), dir.y);
	vec3 sun_dir = normalize(vec3(-0.72, 0.108, -1.0));
	float sun = distance(dir, sun_dir);
	color += vec3(0.29, 0.13, 0.041) * exp(-sun * 6.0);
	// Combine broad horizontal clouds with finer noise and fade them near the horizon and zenith.
	float n = cloud(uv * vec2(7.5, 47.0)) * 0.76 + cloud(uv * vec2(19.0, 95.0)) * 0.24;
	float clouds = smoothstep(0.54, 0.70, n) * smoothstep(0.04, 0.16, elevation) * (1.0 - smoothstep(0.25, 0.53, elevation));
	color = mix(color, vec3(0.93, 0.57, 0.61), clouds * 0.70);
	// Alternate bands across the lower part of the solar disk.
	float lines = step(0.26, fract((dir.y - 0.03) * 101.0));
	float disk = 1.0 - step(0.085, sun);
	color = mix(color, vec3(1.0, 0.85, 0.52), disk * mix(lines, 1.0, step(0.092, dir.y)));
	// Place sparse stars on an angular grid and fade them into the darker upper sky.
	vec2 star_uv = uv * vec2(98.0, 102.0);
	float stars = step(0.986, hash(floor(star_uv))) * step(length(fract(star_uv) - 0.5), 0.11);
	color += stars * smoothstep(0.19, 0.36, elevation) * vec3(0.65, 0.56, 0.44);
	COLOR = color;
}
