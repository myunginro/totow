// Banner of an army piece: pole, crossbar and a hanging cloth with the nation's emblem.
// The whole banner turns about its pole to face the camera, and the cloth leans back under a high camera,
// so the emblem stays readable from any yaw and from bird's eye.
// COLOR.a: 1 = cloth, 0 = hardware (drawn in COLOR.rgb). Cloth UV: (0,0) top left .. (1,1) bottom right.
shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform;
stencil_mode write, compare_always, 7;      // so that army_ring.gdshader's line passes behind it

uniform vec4 nation : source_color = vec4(0.7, 0.2, 0.2, 1.0);
uniform sampler2D crest : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool has_crest = false;
uniform float pivot_y = 0.4;
uniform float march = 0.0;
uniform float wide = 0.0;          // 1: a flag flying to the right of the pole, crest left, room for a number right
uniform float wash = 0.0;          // toward the ink-and-wash look: paler colours, thin border
uniform float phase = 0.0;

const float ASPECT = 1.11; // cloth height / width
const vec2 FLAG = vec2(0.29, 0.165);      // as in army_model.gd
varying float fold;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 to_cam = INV_VIEW_MATRIX[2].xyz;
	vec3 cam_right = INV_VIEW_MATRIX[0].xyz;
	vec3 right = normalize(vec3(cam_right.x, 0.0, cam_right.z));
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 fwd = cross(right, up);
	vec3 p = VERTEX;
	if (wide > 0.5) {
		if (COLOR.a > 0.5) {
			p.x = UV.x * FLAG.x;
			p.y = pivot_y - UV.y * FLAG.y;
		} else if (p.y > pivot_y - 0.02 && p.y < pivot_y + 0.01) {
			p = vec3(0.0, pivot_y, 0.0);          // no crossbar
		} else {
			p.xz *= 0.7;
		}
	}
	vec3 world;
	fold = 0.0;
	if (COLOR.a > 0.5) {
		float tilt = clamp(asin(clamp(to_cam.y, -1.0, 1.0)) * 0.65, 0.0, 1.0);
		vec3 down = -up * cos(tilt) + fwd * sin(tilt);
		vec3 face = fwd * cos(tilt) + up * sin(tilt);
		float w = sin(TIME * (2.2 + 4.0 * march) + UV.x * 4.0 + UV.y * 3.0 * (1.0 - wide) + phase);
		float loose = mix(UV.y, UV.x * 0.7, wide);
		float sway = sin(TIME * 1.3 + phase) * 0.009 * UV.y * (1.0 - wide);
		fold = w * loose;
		float drop = pivot_y - p.y;
		world = origin + s * (up * pivot_y + right * (p.x + sway) + down * drop
				+ face * (p.z + w * (0.009 + 0.006 * march) * loose));
		NORMAL = mat3(VIEW_MATRIX) * face;
	} else {
		world = origin + s * (right * p.x + up * p.y + fwd * p.z);
		NORMAL = mat3(VIEW_MATRIX) * fwd;
	}
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
}

void fragment() {
	if (COLOR.a < 0.5) {
		ALBEDO = pow(COLOR.rgb, vec3(2.2));
	} else if (wide > 0.5) {
		vec2 at = UV * FLAG;
		vec2 far = min(at, FLAG - at);
		vec3 col = mix(nation.rgb, vec3(dot(nation.rgb, vec3(0.3, 0.55, 0.15))), wash * 0.6);
		vec2 cuv = (at - vec2(FLAG.y * 0.52, FLAG.y * 0.5)) / (FLAG.y * 0.86) + 0.5;
		if (has_crest && min(cuv.x, cuv.y) > 0.0 && max(cuv.x, cuv.y) < 1.0) {
			vec4 t = texture(crest, cuv);
			col = mix(col, t.rgb, smoothstep(0.2, 0.7, t.a));
		}
		col = mix(vec3(0.022, 0.015, 0.01), col, smoothstep(0.005, 0.008, min(far.x, far.y)));
		ALBEDO = col * (0.94 + 0.12 * fold);
	} else {
		// swallowtail
		if (UV.y > 0.82 && abs(UV.x - 0.5) < (UV.y - 0.82) * 1.9) {
			discard;
		}
		vec3 ink = vec3(0.022, 0.015, 0.01);
		vec3 gold = vec3(0.55, 0.36, 0.09);
		vec3 paper = vec3(0.76, 0.66, 0.45);
		vec3 col = nation.rgb;
		float side = min(UV.x, 1.0 - UV.x);
		float notch = (abs(UV.x - 0.5) - (UV.y - 0.82) * 1.9);
		float edge = min(min(side, UV.y * ASPECT), (1.0 - UV.y) * ASPECT);
		if (UV.y > 0.82) {
			edge = min(edge, notch * 0.5);
		}
		// a pale roundel keeps the emblem clear of the nation colour
		vec2 q = vec2(UV.x - 0.5, (UV.y - 0.45) * ASPECT);
		col = mix(col, paper, 1.0 - smoothstep(0.37, 0.39, length(q)));
		if (has_crest) {
			vec2 cuv = q / 0.86 + 0.5;
			if (cuv.x > 0.0 && cuv.x < 1.0 && cuv.y > 0.0 && cuv.y < 1.0) {
				vec4 t = texture(crest, cuv);
				col = mix(col, t.rgb, t.a);
			}
		}
		if (wash > 0.0) {
			col = mix(col, vec3(dot(col, vec3(0.3, 0.55, 0.15))), wash * 0.6);
			col = mix(col, vec3(0.88, 0.85, 0.77), wash * 0.35);
			col = mix(col, ink, 1.0 - smoothstep(0.02, 0.03, edge));
		} else if (edge < 0.035) {
			col = ink;
		} else if (edge < 0.085) {
			col = gold;
		}
		ALBEDO = col * (0.94 + 0.09 * fold);
	}
}
