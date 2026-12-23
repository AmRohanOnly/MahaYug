shader_type canvas_item;
uniform vec4 bounds;
void fragment(){
 vec2 p=(UV-bounds.xy)/bounds.zw;
 vec2 edge=min(p,1.-p);
 float fade=smoothstep(0.,.14,edge.x)*smoothstep(0.,.17,edge.y);
 COLOR=texture(TEXTURE,UV)*vec4(1.,1.,1.,fade);
}
