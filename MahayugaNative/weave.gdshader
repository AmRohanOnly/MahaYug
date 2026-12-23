shader_type spatial;
render_mode cull_disabled;
uniform sampler2D brocade : repeat_enable,filter_linear_mipmap;
uniform vec4 cloth_color:source_color;
uniform bool gilt=false;
uniform bool leather=false;
varying vec3 bind;
void vertex(){bind=vec3(UV2,0.);}
void fragment(){
 vec2 p=bind.xy;
 vec3 a=texture(brocade,p*vec2(1.64,1.35)).rgb;
 vec3 b=texture(brocade,p*vec2(4.,5.)).rgb;
 float motif=smoothstep(.51,.85,a.g);
 float grain=clamp(a.r-.5,-.28,.28);
 vec3 weave=cloth_color.rgb*(.85+grain+.33*b.b);
 float braid=smoothstep(.8,.98,cos(168.*p.y+3.*sin(p.x*14.)));
 vec3 gold=vec3(.89,.405,.047)*(1.+grain*.72);
 float inlay=gilt?1.:max(motif*.61,braid*.6);
 ALBEDO=mix(weave,gold,inlay);
 METALLIC=mix(.1,.74,inlay);
 ROUGHNESS=clamp(.5-.21*inlay+grain*.49,.16,.81);
}
