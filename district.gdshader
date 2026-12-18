shader_type spatial;

uniform vec3 tint : source_color;
uniform int pattern=0;
varying vec3 wp;
varying vec3 normal_world;

float hash(vec2 p){
	vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	normal_world=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 n=abs(normal_world);
	vec2 p=n.y>.62?wp.xz:vec2(n.x>n.z?wp.z:wp.x,wp.y);
	float mottling=noise(p*2.)*.55+noise(p*8.)*.25+noise(p*4.)*.2;
	float grit=.5;
	vec3 col=tint*(.69+.49*mottling+.17*grit);
	float wet=smoothstep(.47,.68,mottling);
	ROUGHNESS=.87;
	if(pattern==3){
		float oxide=smoothstep(.52,.78,mottling+.11*grit);
		col=mix(col,vec3(.075,.19,.165),oxide*.72);
		METALLIC=.48;
		ROUGHNESS=.32+.26*oxide;
	}else{
		vec2 scale=pattern==0?vec2(1.1,.58):pattern==1?vec2(.5,.23):pattern==2?vec2(2.4,.24):vec2(.68);
		vec2 uv=p/scale;
		uv.x+=mod(floor(uv.y),2.)*.5;
		float tile=hash(floor(uv));
		vec2 d=(.5-abs(fract(uv)-.5))*scale;
		float edge=min(d.x,d.y);
		float aa=clamp(length(fwidth(p))*.54,.009,.09);
		col*=.8+.38*tile;
		if(pattern==0){
			col*=1.-.26*wet;
			ROUGHNESS=.97;
			SPECULAR=.02;
			col+=vec3(.018,.044,.052)*wet;
			float stripe=abs(abs(p.y-7.)-1.07);
			if(stripe<.054 && noise(p*12.)>.34 && mod(p.x,1.6)<1.28) col=mix(col,vec3(.87,.49,.13),.79);
		}
		if(pattern==2) col*=.71+.47*noise(p*vec2(3.,12.));
		if(pattern==4 && tile>.5) col*=vec3(.59,.81,.75);
		col*=1.-.31*(1.-smoothstep(.0,.016+aa,edge))*.024/(aa+.014);
		
	}
	ALBEDO=col;
}
