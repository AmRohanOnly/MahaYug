shader_type sky;
uniform sampler2D painting : source_color, filter_linear, repeat_disable;
void sky(){
 float angle=atan(EYEDIR.x,-EYEDIR.z);
 float x=1.0-abs(mod(0.5+angle*0.63662,2.0)-1.0);
 float y=clamp(0.432-asin(EYEDIR.y)*1.15,0.001,0.999);
 vec3 c=texture(painting,vec2(x,y)).rgb;
 COLOR=c*.77;
}
