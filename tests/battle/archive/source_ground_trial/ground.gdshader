shader_type canvas_item;
render_mode unshaded;
uniform sampler2D dirt_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D stone_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D blend_breakup : filter_nearest, repeat_enable;
uniform sampler2D grass_mask : filter_linear, repeat_disable;
// 一张 128px 贴图覆盖 4×4 逻辑格；世界画布按整数像素采样。
uniform float repeat_cells = 4.0;
// 石砖明暗反差；降低后深缝接近周围浅地痕，交互格线仍独立显示。
uniform float stone_contrast = 0.28;
// 本轮作者要求：用对照图下排的草地纹理铺满主地面。
uniform bool grass_as_base = false;
varying vec2 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;}
void fragment(){
 vec2 delta=floor(world_pos)+.5-vec2(320.,80.);
 vec2 cell=vec2(delta.x/24.+delta.y/12.,-delta.x/24.+delta.y/12.)*.5;
 vec2 uv=(cell+.5)/repeat_cells;
 vec3 soil=texture(dirt_tex,uv).rgb;
 vec3 grass=texture(grass_tex,uv).rgb;
 // 遮罩外围留一格，保证边缘不重复拉伸最后一格。
 float blend=texture(grass_mask,(cell+1.5)/10.).r;
 blend=smoothstep(.08,.75,blend);
 // 大尺度分布由小样设计；源遮罩只负责交界细节，并非随机逐格选材质。
 float breakup=texture(blend_breakup,uv*.73+vec2(.17,.31)).r;
 float path_center=3.6+sin(cell.y*.64)*1.1;
 float path_distance=abs(cell.x-path_center);
 float grass_weight=smoothstep(.72,1.42,path_distance+(breakup-.5)*.85);
 grass_weight=max(grass_weight,blend*.82);
 vec3 terrain=mix(soil,grass,grass_weight);
 // 残存铺砖集中在道路上半段，每块砖与一格对齐。
 float stone_distance=max(abs(cell.x-3.25)-1.35,abs(cell.y-1.9)-2.35);
 float stone_weight=1.-smoothstep(-.22,.38,stone_distance+(breakup-.5)*.9);
 stone_weight*=1.-smoothstep(.68,.94,breakup);
 vec3 stone=texture(stone_tex,uv).rgb;
 stone=mix(vec3(.59,.575,.49),stone,stone_contrast);
 terrain=mix(terrain,stone,stone_weight);
 COLOR=vec4(grass_as_base ? grass : terrain,1.);
}
