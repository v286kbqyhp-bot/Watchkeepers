shader_type canvas_item;
render_mode unshaded;
#include "res://battle/board/board_projection.gdshaderinc"
uniform sampler2D water_field : filter_nearest, repeat_disable;
varying vec2 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;}
void fragment(){
 vec2 pixel=floor(world_pos)+.5;
 vec2 field_uv=board_field_uv(pixel);
 if(any(lessThan(field_uv,vec2(0.))) || any(greaterThanEqual(field_uv,vec2(1.)))){
  COLOR.a=0.;
 }else{
  vec3 field=texture(water_field,field_uv).rgb;
  // 与地面共用实际侵蚀后的水域，不能只按角色所在格判断。
  COLOR.a*=step(.5,field.r)*smoothstep(0.,1.5,field.g*24.);
 }
}
