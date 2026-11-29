// Waterline-height band adapted from Bruno Simon folio-2025 MeshDefaultMaterial.
// MIT: see WADING_LICENSE.md. Local 2D height replaces world-space elevation.
shader_type canvas_item;
render_mode unshaded;
uniform float immersion = 0.0;
uniform float calf_depth = 5.0;
varying vec2 body_pos;
void vertex(){body_pos=VERTEX;}
void fragment(){
 vec4 base=texture(TEXTURE,UV)*COLOR;
 float waterline=-calf_depth*immersion;
 if(immersion>0.01){
  if(body_pos.y>waterline){base.a=0.0;}
  else if(abs(body_pos.y-waterline)<0.8){
   base.rgb=mix(base.rgb,vec3(0.88,0.97,0.94),immersion);
  }
 }
 COLOR=base;
}
