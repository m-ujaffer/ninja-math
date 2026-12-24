shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// Voxel blocks above the floor. Anything between the camera and the player
// gets a dithered see-through hole so walls and tree canopies never hide
// Kiko (the standard iso-dungeon "x-ray" trick). Shadows are unaffected.

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform vec3 player_pos = vec3(0.0);
uniform vec3 view_dir = vec3(0.0, -0.6, -0.8);   // camera forward, world space
uniform float radius = 2.4;

varying vec3 world_pos;

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int idx = x + y * 4;
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[idx]) + 0.5) / 16.0;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 cam_fwd = -INV_VIEW_MATRIX[2].xyz;
	// Only cut in the main camera pass: in the shadow pass the "camera" is
	// the sun, whose forward differs from the main camera's.
	if (dot(cam_fwd, normalize(view_dir)) > 0.995) {
		vec3 v = world_pos - (player_pos + vec3(0.0, 0.9, 0.0));
		float toward = dot(v, -normalize(view_dir));
		if (toward > 0.35) {
			float perp = length(v + normalize(view_dir) * toward);
			float k = smoothstep(radius, radius * 0.55, perp);
			if (k > bayer4(FRAGCOORD.xy / 2.0)) {
				discard;
			}
		}
	}
	vec4 tex = texture(atlas, UV);
	ALBEDO = tex.rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
}
