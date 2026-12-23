shader_type spatial;
uniform vec4 skin_color : source_color;
uniform vec4 fabric : source_color;
uniform bool sleeves=true;
varying vec3 rest;
void vertex(){rest=vec3(UV2,0.0);}
void fragment(){
 float y=rest.y;
 float x=abs(rest.x);
 float top=1.575-.086*max(0.,1.-x*5.);
 float bottom=1.175+.065*x;
 bool vest=sleeves && y<top && y>bottom && x<.31;
 float border=min(min(top-y,y-bottom),.31-x);
 bool trim=vest && (border<.018 || abs(border-.034)<.003 || abs(y-1.34+.53*rest.x)<.016);
 vec3 silk=fabric.rgb*(.86+.13*sin(56.*rest.x+6.*y));
 ALBEDO=trim?vec3(.95,.46,.064):(vest?silk:skin_color.rgb);
 METALLIC=trim?.7:.06;
 ROUGHNESS=trim?.26:(vest?.42:.52);
}
