// PS1-style alpha-cutout foliage (grass tufts): nearest-neighbor pixel art,
// double-sided crossed quads, per-instance MultiMesh colour tint, and the
// same screen-grid vertex wobble as ps1.gdshader.
shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_disabled;

uniform sampler2D tex : source_color, filter_nearest, hint_default_white;
uniform float snap_lines = 320.0;

varying vec2 v_uv;
varying vec3 v_col;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 grid = vec2(snap_lines * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, snap_lines) * 0.5;
	if (snap_lines > 0.0) {
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	POSITION = clip;
	v_uv = UV;
	v_col = COLOR.rgb;
}

void fragment() {
	vec4 t = texture(tex, v_uv);
	if (t.a < 0.5) {
		discard;
	}
	ALBEDO = t.rgb * v_col;
}
