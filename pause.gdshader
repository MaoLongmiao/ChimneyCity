shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene_tex : hint_screen_texture, filter_nearest, repeat_disable;
void fragment() {
    vec3 rgb=texture(scene_tex,SCREEN_UV).rgb;
    float tone=dot(rgb,vec3(0.2126,0.7152,0.0722));
    COLOR=vec4(vec3(tone),1.0);
}
