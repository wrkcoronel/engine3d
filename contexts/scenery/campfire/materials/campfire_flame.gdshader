shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D flame_sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec2 sheet_cells = vec2(16.0, 4.0);
uniform float frames_per_second = 26.0;
uniform float start_frame = 0.0;
uniform float brightness = 3.0;
uniform float mirrored = 0.0;
uniform vec3 tint = vec3(1.0, 0.82, 0.62);
uniform float softness = 0.12;

void vertex() {
	vec3 flame_origin = MODEL_MATRIX[3].xyz;
	vec3 toward_camera = CAMERA_POSITION_WORLD - flame_origin;
	toward_camera.y = 0.0;
	vec3 facing = normalize(toward_camera + vec3(0.0001, 0.0, 0.0));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), facing));
	float width = length(MODEL_MATRIX[0].xyz);
	float height = length(MODEL_MATRIX[1].xyz);
	vec3 world_position = flame_origin + side * VERTEX.x * width + vec3(0.0, VERTEX.y * height, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world_position, 1.0)).xyz;
}

vec3 frame_color(vec2 cell_uv, float frame) {
	float frame_count = sheet_cells.x * sheet_cells.y;
	float wrapped = mod(frame, frame_count);
	vec2 cell = vec2(mod(wrapped, sheet_cells.x), floor(wrapped / sheet_cells.x));
	vec2 safe_uv = clamp(cell_uv, vec2(0.015), vec2(0.985));
	return texture(flame_sheet, (cell + safe_uv) / sheet_cells).rgb;
}

void fragment() {
	vec2 cell_uv = UV;
	cell_uv.x = mix(cell_uv.x, 1.0 - cell_uv.x, mirrored);
	float moment = TIME * frames_per_second + start_frame;
	vec3 color = mix(frame_color(cell_uv, floor(moment)), frame_color(cell_uv, floor(moment) + 1.0), fract(moment));
	float scene_depth = texture(depth_texture, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene_depth, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	float soft_edge = clamp(gap / softness, 0.0, 1.0);
	float base_fade = smoothstep(0.0, 0.12, 1.0 - UV.y);
	ALBEDO = color * tint * brightness * soft_edge * base_fade;
}
