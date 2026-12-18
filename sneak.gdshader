shader_type canvas_item;
uniform vec2 eye=vec2(.5);
void fragment(){
	vec2 offset=(UV-eye)*vec2(1.55,1.);
	COLOR=vec4(.018,.043,.106,.06+.52*smoothstep(.13,.68,length(offset)));
}
