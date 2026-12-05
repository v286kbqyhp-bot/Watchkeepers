shader_type canvas_item;
render_mode unshaded;
uniform sampler2D dirt_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D stone_tex : source_color, filter_nearest, repeat_enable;
// 基础 TEXTURE 槽复用原 blend_breakup；RGB 区域图合并三种地形标记。
uniform sampler2D terrain_regions : filter_nearest, repeat_disable;
#include "res://battle/terrain/water/water_surface.gdshaderinc"
uniform sampler2D sand_color : source_color, filter_linear_mipmap, repeat_enable;
// 原法线和高度分别置于数组第 0、1 层；不改变素材、UV 或滤波。
uniform sampler2DArray sand_details : filter_linear_mipmap, repeat_enable;
uniform bool sand_enabled = true;
uniform float sand_span = 3.5;
// 孤立格约 7/8 面积：每边收进 (1-sqrt(7/8))/2 格。
uniform float sand_margin = 0.0323;
uniform float edge_softness = 0.012;
// 仅为少数共边的短痕提亮底色；0 关闭，0.15 表示最多增加 15% 的本色亮度。
uniform float grid_highlight : hint_range(0.0, 1.0) = 0.15;
varying vec2 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;}
float patch(vec2 p,vec2 center,vec2 size){return length((p-center)/size);}
float broken_edge(float axis, float along, float half_row, float orientation) {
 float edge = floor(axis + 0.5);
 if (edge < 1.0 || edge >= BOARD_SIDE || along < 0.0 || along >= BOARD_SIDE ||
     floor(axis - half_row) == floor(axis + half_row)) return 0.0;
 // 两侧共用这条边的编号；短痕固定在地面，随视口缩放也不会闪动或接成菱形。
 vec2 key = vec2(edge + orientation, floor(along));
 if (water_hash(key) > 0.36) return 0.0;
 float start = mix(0.13, 0.58, water_hash(key + 11.0));
 float span = mix(0.16, 0.32, water_hash(key + 23.0));
 float t = fract(along) - start;
 return smoothstep(0.0, 0.04, t) * (1.0 - smoothstep(span - 0.04, span, t));
}
float sand_cell(vec2 c){
 if(any(lessThan(c,vec2(0.))) || any(greaterThan(c,vec2(7.)))) return 0.;
 return step(.5,texture(terrain_regions,(c+vec2(2.5))/12.).r);
}
// 水格中心采样只用于邻接判定；岸线细节仍使用原水面距离场。
float water_cell(vec2 c){
 if(!water_enabled || any(lessThan(c,vec2(0.))) || any(greaterThan(c,vec2(7.)))) return 0.;
 return step(.5,texture(water_field,board_field_uv(board_world(c))).r);
}
float shore_segment(vec2 p,vec2 a,vec2 b){
 vec2 v=b-a;
 return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
// 仅沙-水共边生成沙岸；凹凸角共用同一距离，不各自留缝。
float sand_shore_distance(vec2 p){
 vec2 c=floor(p+.5);
 float d=4.;
 for(int y=-1;y<=1;y++){
  for(int x=-1;x<=1;x++){
   vec2 q=c+vec2(float(x),float(y));
   if(sand_cell(q)>.5){
    if(water_cell(q+vec2(1,0))>.5) d=min(d,shore_segment(p,q+vec2(.5,-.5),q+vec2(.5,.5)));
    if(water_cell(q-vec2(1,0))>.5) d=min(d,shore_segment(p,q+vec2(-.5,-.5),q+vec2(-.5,.5)));
    if(water_cell(q+vec2(0,1))>.5) d=min(d,shore_segment(p,q+vec2(-.5,.5),q+vec2(.5,.5)));
    if(water_cell(q-vec2(0,1))>.5) d=min(d,shore_segment(p,q+vec2(-.5,-.5),q+vec2(.5,-.5)));
   }
  }
 }
 return d;
}
// 对非沙格的方形边界求距离；同类共边不收缩，凹角仅有很小圆角。
float sand_edge_distance(vec2 cell){
 vec2 c=floor(cell+.5);
 float d=2.;
 for(int y=-1;y<=1;y++){
  for(int x=-1;x<=1;x++){
   vec2 other=c+vec2(float(x),float(y));
   if(sand_cell(other)<.5){
    d=min(d,length(max(abs(cell-other)-vec2(.5),vec2(0.))));
   }
  }
 }
 return d;
}
void fragment(){
 vec2 cell=board_cell(floor(world_pos)+.5);
 vec2 uv=(cell+.5)/4.;
 float breakup=texture(TEXTURE,uv*.69+vec2(.17,.31)).r;
 float fine=texture(TEXTURE,uv*1.91+vec2(.47,.09)).r;
 vec2 warped=cell+vec2(breakup-.5,fine-.5)*.72;
 // 面状泥土斑块，独立分布，没有道路中心线或贯穿条带。
 float soil_shape=min(patch(warped,vec2(1.1,1.4),vec2(2.6,2.0)),
                     patch(warped,vec2(5.8,5.3),vec2(2.5,1.9)));
 soil_shape=min(soil_shape,patch(warped,vec2(1.7,6.4),vec2(1.45,1.2)));
 soil_shape=min(soil_shape,patch(warped,vec2(6.9,.1),vec2(1.65,1.45)));
 soil_shape=min(soil_shape,patch(warped,vec2(2.7,.4),vec2(1.4,1.25)));
 soil_shape=min(soil_shape,patch(warped,vec2(4.5,6.7),vec2(1.55,1.25)));
 float soil_weight=1.-smoothstep(.88,1.12,soil_shape+(fine-.5)*.36);
 vec3 dirt=texture(dirt_tex,uv).rgb;
 vec3 grass=texture(grass_tex,uv).rgb;
 // 草地内部有相连的深浅色块，不增加高草丛或物件。
 float tone=texture(TEXTURE,uv*.31+vec2(.53,.7)).r;
 grass*=mix(vec3(.91,.95,.87),vec3(1.06,1.035,1.0),tone);
 vec3 terrain=mix(grass,dirt,soil_weight);
 // 地洞保留其原地表种类；草底由同一地面材质绘制，洞层读取实际结果。
 float grass_pit=texture(terrain_regions,(floor(cell+.5)+vec2(2.5))/12.).b;
 vec2 grass_local=abs(fract(cell+.5)-.5);
 float grass_blend=1.-smoothstep(.32,.50,max(grass_local.x,grass_local.y));
 terrain=mix(terrain,grass,grass_pit*grass_blend);
 // 稀疏铺砖片区由布局图控制；接缝对齐逻辑格，残边被土草覆盖。
 float slab=texture(terrain_regions,(floor(cell+.5)+vec2(2.5))/12.).g;
 vec2 local=fract(cell+.5);
 float rim=min(min(local.x,1.-local.x),min(local.y,1.-local.y));
 float erosion=.012+(1.-slab)*.15+max(0.,fine-.40)*.17;
 float stone_weight=step(.1,slab)*smoothstep(erosion,erosion+.035,rim);
 float corner_cut=min(local.x+local.y,2.-local.x-local.y);
 stone_weight*=smoothstep(.10+breakup*.13,.16+breakup*.13,corner_cut);
 stone_weight*=1.-smoothstep(.79,.94,breakup+fine*.12);
 vec3 stone=mix(vec3(.59,.575,.49),texture(stone_tex,uv).rgb,.28);
 vec3 land=mix(terrain,stone,stone_weight);
 vec2 sand_uv=(cell+.5)/sand_span;
 float distance_to_edge=sand_edge_distance(cell);
 float height=texture(sand_details,vec3(sand_uv,1.)).r;
 float margin=sand_margin+(height-.5)*.006+(fine-.5)*.004;
 float coverage=sand_cell(floor(cell+.5))*smoothstep(margin-edge_softness*.5,margin+edge_softness*.5,distance_to_edge);
 float shore_distance=sand_shore_distance(cell);
 float shore=(1.-smoothstep(.10,.65,shore_distance))*(sand_enabled ? 1. : 0.);
 float shore_fill=(1.-smoothstep(.10,.22,shore_distance))*max(sand_cell(floor(cell+.5)),water_cell(floor(cell+.5)));
 coverage=max(coverage,shore_fill);
 coverage*=sand_enabled ? 1. : 0.;
 vec3 n=normalize(texture(sand_details,vec3(sand_uv,0.)).rgb*2.-1.);
 float ripple_light=clamp(.98+n.y*.85+n.x*.25,.68,1.27);
 vec3 sand_base=texture(sand_color,sand_uv).rgb*vec3(1.70,1.60,1.40);
 // 岸边波纹逐渐减弱，湿沙只轻微变色，不叠加原有深色岸边。
 vec3 sand=sand_base*mix(ripple_light,1.+(ripple_light-1.)*.4,shore);
 sand*=mix(vec3(1.),vec3(.96,.97,.96),shore);
 land=mix(land,sand,coverage);
 vec3 result=shade_water_with_shore(land,floor(world_pos)+.5,uv,sand,shore);
 vec2 tile = board_cell(world_pos) + 0.5;
 vec2 half_row = abs(dFdy(tile)) * 0.5;
 float line = max(broken_edge(tile.x, tile.y, half_row.x, 0.0), broken_edge(tile.y, tile.x, half_row.y, 17.0));
 COLOR=vec4(result * (1.0 + line * grid_highlight),1.);
}
