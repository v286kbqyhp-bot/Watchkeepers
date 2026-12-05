// Adapted from binbun, Parallax mapping (CC0):
// https://godotshaders.com/shader/parallax-mapping-2/
shader_type canvas_item;
render_mode unshaded;
#include "res://battle/board/board_projection.gdshaderinc"
// 捕获地面实际渲染结果，洞壁从本格纹理延伸，不使用统一棕色。
uniform sampler2D ground_screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D pit_cells : filter_nearest, repeat_disable;
uniform sampler2D noise_texture : filter_nearest, repeat_enable;
uniform int layers = 12;
uniform float depth_amount = 0.65;
uniform float fade_amount = 1.8;
uniform float flow_speed = 0.035;
uniform float clock = 0.0;
varying vec2 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;}
vec2 to_polar(vec2 uv){
 uv=uv*2.0-1.0;
 return vec2(atan(uv.x,uv.y)/3.14159265,length(uv))/2.0;
}
float overlay(float a,float b){return mix(2.0*a*b,1.0-2.0*(1.0-a)*(1.0-b),step(0.5,a));}
void fragment(){
 vec2 pixel=floor(world_pos)+0.5;
 vec2 cell=board_cell(pixel);
 vec2 tile=floor(cell+0.5);
 vec2 uv=(cell-tile)/0.88+0.5;
 float inside=step(0.0,tile.x)*step(0.0,tile.y)*(1.0-step(8.0,tile.x))*(1.0-step(8.0,tile.y));
 float enabled=texture(pit_cells,(tile+0.5)/8.0).r*inside;
 vec2 polar=to_polar(uv);
 float rim_noise=texture(noise_texture,vec2(polar.x*2.0,0.37)).r;
 float radius=length(uv*2.0-1.0);
 float rim_radius=0.78+(rim_noise-0.5)*0.08;
 float aperture=1.0-step(rim_radius,radius);
 float value=0.0;
 // Vertical depth projected into logical tile coordinates scales with cot(elevation).
 // 0.62 was the authored layer displacement at the original 30-degree camera.
 float sine=BOARD_HALF_TILE.y/BOARD_HALF_TILE.x;
 float layer_offset=0.62*sqrt(1.0-sine*sine)/(sine*sqrt(3.0));
 for(int i=0;i<layers;i++){
  float t=float(i)/float(layers);
  // 固定等轴镜头：两逻辑轴的相同偏移投影为竖向深度。
  vec2 layer_uv=uv+vec2(layer_offset)*t*depth_amount;
  float circle=clamp((length(layer_uv*2.0-1.0)-0.2)/0.8,0.0,1.0);
  vec2 noise_uv=to_polar(layer_uv);
  noise_uv.y+=clock*flow_speed;
  noise_uv+=t;
  float noise=texture(noise_texture,noise_uv).r;
  float layer_value=step(0.5,overlay(circle,noise));
  value=max(value,layer_value*pow(1.0-t,fade_amount));
 }
 value=floor(value*5.0)/5.0;
 vec3 ground=textureLod(ground_screen,SCREEN_UV,0.0).rgb;
 // 硬洞口：外部完全透明，不再沿草地铺径向渐暗。
 // 洞壁保留原地面纹理，只在洞口以内显示视差深度。
 float shade=0.045+value*0.82;
 vec3 wall=ground*shade;
 COLOR=vec4(wall,enabled*aperture);
}
