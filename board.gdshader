shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
uniform vec4 fill : source_color;
uniform vec4 edge : source_color;
uniform float weight;
varying float top;
varying vec2 local;
void vertex(){
	top=NORMAL.y;
	local=VERTEX.xz;
}
void fragment(){
	vec2 uv=weight>.02 ? local/.955+.5 : UV;
	vec2 dist=min(uv,vec2(1.0)-uv);
	float d=min(dist.x,dist.y);
	float aa=max(fwidth(d),0.002);
	float line=1.0-smoothstep(weight-aa*.45,weight+aa*.45,d);
	float rim=1.0-smoothstep(weight,weight+aa*1.3,d);
	vec4 col=mix(mix(fill,vec4(.02,.035,.055,.74),rim),edge,line);
	if(top<.5){
		col=vec4(edge.rgb*.28,.92);
	} else if(weight>.02) {
		float bevel=1.0-smoothstep(weight,weight+.045,d);
		float shade=dist.x<dist.y ? sign(.5-uv.x) : sign(.5-uv.y);
		col.rgb+=edge.rgb*(shade*.19*bevel);
	}
	ALBEDO=col.rgb;
	ALPHA=col.a;
}
