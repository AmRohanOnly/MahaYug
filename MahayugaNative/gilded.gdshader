shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.045,0.03,0.095,0.93);
uniform float ratio=4.;
uniform float hot=0.;
void fragment(){
 vec2 q=abs(UV*2.-1.);
 float h=max(q.y,(q.x-1.)*ratio+1.);
 h=max(h,(q.x-1.)*ratio+.56*q.y+0.68);
 float glint=pow(0.5+0.5*sin(UV.x*11.+TIME*1.6),8.);
 vec3 gold=mix(vec3(.57,.24,.045),vec3(1.,.85,.41),.3+.5*q.y+.2*glint);
 vec3 bg=tint.rgb*(1.14-.65*UV.y)+vec3(.22,.095,.008)*pow(h,6.)*(.5+hot);
 bg+=hot*vec3(.35,.12,.004)*(1.-q.x)*(.35+q.y);
 vec3 col=mix(bg,gold,smoothstep(.88,.92,h));
 col=mix(col,vec3(1.,.91,.58),smoothstep(.94,.96,h));
 float a=(1.-smoothstep(.965,1.,h))*tint.a;
 COLOR=vec4(col,a);
}
