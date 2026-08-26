shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.07, 0.09, 0.11);
uniform vec3 line_color : source_color = vec3(0.16, 0.38, 0.42);
uniform vec3 accent_color : source_color = vec3(0.10, 0.22, 0.24);
uniform float meters_x = 32.0;
uniform float meters_z = 24.0;
uniform float cell_size = 1.0;
uniform float line_width = 0.025;

void fragment() {
	vec2 world_uv = vec2(UV.x * meters_x, UV.y * meters_z);
	vec2 cell = world_uv / cell_size;
	vec2 grid = abs(fract(cell) - 0.5);
	vec2 aa = fwidth(cell);
	float line_x = 1.0 - smoothstep(line_width - aa.x, line_width + aa.x, grid.x);
	float line_z = 1.0 - smoothstep(line_width - aa.y, line_width + aa.y, grid.y);
	float line = max(line_x, line_z);

	float tile = step(0.5, fract((floor(cell.x) + floor(cell.y)) * 0.5));

	vec3 color = mix(base_color, accent_color, tile * 0.35);
	color = mix(color, line_color, line * 0.85);

	ALBEDO = color;
	ROUGHNESS = 0.82;
	METALLIC = 0.05;
}
