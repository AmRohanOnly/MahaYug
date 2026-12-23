shader_type spatial;
uniform sampler2D rock:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D relief:hint_normal,repeat_enable,filter_linear_mipmap;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 uv=pos.xz*.28;
 vec3 albedo=texture(rock,uv).rgb;
 vec3 crosshatch=texture(rock,uv.yx*.38).rgb;
 float h=albedo.r+crosshatch.g;
 float vein=abs(sin(dot(pos.xz,vec2(1.33,1.83))+2.2*crosshatch.r+albedo.g*.83));
 float fracture=(1.-smoothstep(.009,.065,vein))*smoothstep(.27,.61,h);
 ALBEDO=albedo*vec3(.19,.155,.195)*(.55+crosshatch.r);
 NORMAL_MAP=texture(relief,uv).rgb;
 NORMAL_MAP_DEPTH=.65;
 ROUGHNESS=.62+albedo.r*.43;
 METALLIC=.15;
 EMISSION=vec3(1.,.16,.015)*fracture*(1.9+.54*sin(TIME*2.+pos.x));
}
