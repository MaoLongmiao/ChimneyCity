shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
float lum(vec3 v){return dot(v,vec3(.27,.60,.13));}
void fragment(){
	vec2 cell = SCREEN_PIXEL_SIZE*max(2.,floor(1./SCREEN_PIXEL_SIZE.y/310.+.5));
	vec2 pos=floor(SCREEN_UV/cell);
	vec2 uv=(pos+.5)*cell;
	vec3 c=texture(screen,uv).rgb;
	float l=lum(c);
	float low=min(lum(texture(screen,uv+vec2(0.,cell.y)).rgb),lum(texture(screen,uv+vec2(cell.x,0.)).rgb));
	float grain=mod(pos.x+pos.y,2.)-.5;
	c=mix(vec3(l),c,1.24);
	c+=vec3(-.016,.005,.062)*(1.-l)+vec3(.084,.016,-.025)*l;
	c=floor(c*vec3(14.,15.,14.)+.52+grain*.33)/vec3(14.,15.,14.);
	c=mix(c,vec3(.055,.066,.127),.46*smoothstep(.19,.36,l-low)*(1.-smoothstep(.65,.88,l)));
	COLOR=vec4(max(c,vec3(.045,.052,.095)),1.);
}
