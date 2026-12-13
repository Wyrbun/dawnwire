// PS1-style world surface: matches ps1.gdshader's vertex snapping and
// Gouraud lighting, projects a crisp nearest-neighbor pixel texture via
// triplanar UVs (world-space for static rooms, local-space for moving
// vehicles/props so textures never swim), plus subtle wall-to-floor AO.
shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_back;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D tex : source_color, filter_nearest, repeat_enable, hint_default_white;
uniform float tex_scale = 0.5;
uniform float snap_lines = 320.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float ground_ao : hint_range(0.0, 0.6) = 0.0;
uniform float floor_y = 0.0;
uniform float use_local = 0.0;

varying vec3 surf_pos;
varying vec3 surf_nrm;
varying float world_y;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 grid = vec2(snap_lines * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, snap_lines) * 0.5;
	if (snap_lines > 0.0) {
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	POSITION = clip;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_y = wp.y;
	if (use_local > 0.5) {
		surf_pos = VERTEX;
		surf_nrm = normalize(NORMAL);
	} else {
		surf_pos = wp;
		surf_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	}
}

void fragment() {
	if (fade < 0.999) {
		const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
		ivec2 p = ivec2(FRAGCOORD.xy) % 4;
		if (fade <= (BAYER[p.y * 4 + p.x] + 0.5) / 16.0) {
			discard;
		}
	}
	vec3 an = abs(surf_nrm);
	vec2 uv;
	if (an.y >= an.x && an.y >= an.z) {
		uv = surf_pos.xz * tex_scale;
	} else if (an.x >= an.z) {
		uv = vec2(surf_pos.z, -surf_pos.y) * tex_scale;
	} else {
		uv = vec2(surf_pos.x, -surf_pos.y) * tex_scale;
	}
	vec3 tex_col = texture(tex, uv).rgb;
	vec3 col = albedo.rgb * tex_col;
	if (ground_ao > 0.001) {
		float h = clamp((world_y - floor_y) / 0.85, 0.0, 1.0);
		float ao = mix(1.0 - ground_ao, 1.0, h);
		col *= ao;
	}
	ALBEDO = col;
}
