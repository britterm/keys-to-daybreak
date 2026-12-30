shader_type canvas_item;
render_mode unshaded;

// Refract two landscapes either side of a wave spreading out from the traveler.
uniform sampler2D present : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D memory : filter_nearest, repeat_disable;
uniform float progress = 0.0;
uniform vec2 origin = vec2(0.5);
uniform vec2 frame_scale = vec2(1.0);

void fragment() {
	vec2 aspect = vec2(1.77778, 1.);
	vec2 delta = (UV - origin) * aspect;
	float radius = length(delta);
	vec2 radial = delta / max(radius, 0.002);
	float p = progress;
	float phase = p*15.0;
	float reach = max(1.55, length(max(origin, vec2(1.0) - origin) * aspect) + 0.31);
	float crest = reach * smoothstep(0.0, 1.0, p) - 0.19;
	float d = radius - crest + 0.025*sin(delta.x*23.0+phase)*cos(delta.y*18.0-phase);
	float shimmer = sin(p*3.14159);
	float band = exp(-abs(d)*10.0)*shimmer;
	float heat = sin(88.0*d - phase) + 0.35*sin(delta.y*190.0+phase);
	vec2 curl = radial*heat*0.017 + vec2(sin(52.0*delta.y+phase), cos(19.0*delta.x-phase))*0.016;
	vec2 warp = curl*(band*2.0 + shimmer*0.22) / aspect * frame_scale;
	vec2 split = radial*band*0.008;
	vec2 a = SCREEN_UV+warp;
	vec2 b = SCREEN_UV-warp*0.7;
	vec3 old = vec3(texture(memory,a+split).r, texture(memory,a).g, texture(memory,a-split).b);
	vec3 next = vec3(texture(present,b-split).r, texture(present,b).g, texture(present,b+split).b);
	vec3 scene = mix(next, old, smoothstep(-0.075,0.075,d));
	float flecks = pow(max(0.0, cos(133.0*delta.y+phase)*sin(213.0*delta.x+phase)),8.0);
	vec3 light = mix(vec3(0.28,0.95,1.0),vec3(1.,0.69,0.23),smoothstep(-0.05,0.04,d));
	scene += light*band*(0.20 + flecks + 0.45*exp(-abs(d)*150.0));
	COLOR = vec4(scene,1.0);
}
