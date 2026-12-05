shader_type canvas_item;
render_mode unshaded;
#include "res://battle/board/board_projection.gdshaderinc"
#include "res://battle/terrain/cracks/crack_pattern.gdshaderinc"
uniform float growth = 0.0;
uniform float opacity = 1.0;
uniform float seed = 1.0;
varying vec2 local_pixel;
void vertex(){local_pixel=VERTEX;}
float crack(vec2 screen){
 // 单格48×36，先对齐屏幕像素，再逆等轴投影。
 return crack_mask(board_cell_offset(screen), growth, seed, 1.0);
}
void fragment(){
 vec2 p=floor(local_pixel)+0.5;
 float m=crack(p);
 float edge=crack(p-vec2(0.0,1.0))*(1.0-m);
 // 局部崩口亮边，不沿整条裂纹描亮。
 edge*=step(0.40,crack_hash(floor(p.x/3.0)+floor(p.y/2.0)*17.0,seed));
 COLOR=vec4(mix(vec3(0.49,0.39,0.23),vec3(0.16,0.115,0.065),m),max(m,edge*0.70)*opacity);
}
