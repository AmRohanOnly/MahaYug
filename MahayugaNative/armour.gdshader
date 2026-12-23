shader_type spatial;
uniform vec4 skin_color : source_color;
uniform vec4 fabric : source_color;
uniform sampler2D detail : repeat_enable,filter_linear_mipmap;
uniform bool demon=false;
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
 if(!vest){
 float eyes=exp(-pow(abs(x-.038)*43.,2.)-pow(abs(y-1.794)*85.,2.));
 float lips=exp(-pow(x*30.,2.)-pow(abs(y-1.731)*125.,2.));
 float chin=1.-smoothstep(1.685,1.757,y);
 float groove=(1.-smoothstep(.0,.014,x))*smoothstep(1.145,1.38,y)*(1.-smoothstep(1.45,1.54,y));
 ALBEDO*=1.-.53*eyes-.21*chin-.24*groove;
 ALBEDO=mix(ALBEDO,vec3(.19,.026,.047),lips*.74);
 if(demon) ALBEDO*=vec3(.65,.49,.46);
 }
 vec3 pat=texture(detail,rest.xy*1.42).rgb;
 float grain=texture(detail,UV*5.).b-.54;
 if(vest && !trim) ALBEDO=mix(ALBEDO,vec3(.73,.315,.026),smoothstep(.51,.93,pat.g)*.49);
 ALBEDO*=1.+.16*grain;
 METALLIC=trim?.7:.06;
 ROUGHNESS=(trim?.26:(vest?.42:.52))+.14*grain;
}
