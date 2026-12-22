shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
varying vec4 tint;
void vertex() {
	tint=COLOR;
}
void fragment() {
	vec4 source=texture(TEXTURE,UV);
	// Keep the luminous falloff of the VFX sheet without a black matte.
	float peak=max(max(source.r,source.g),source.b);
	float opacity=source.a*tint.a;
	COLOR=vec4(source.rgb*tint.rgb*opacity,smoothstep(0.025,0.72,peak)*opacity);
}
