shader_type canvas_item;
uniform vec4 bounds;
void fragment(){
 vec2 p=(UV-bounds.xy)/bounds.zw;
 float r=length(p-.5)*2.;
 vec3 base=texture(TEXTURE,UV).rgb;
 vec3 edge=mix(base,vec3(1.,.71,.24),smoothstep(.935,.965,r));
 COLOR=vec4(edge,1.-smoothstep(.966,1.,r));
}
