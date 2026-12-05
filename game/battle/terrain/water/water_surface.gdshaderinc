#include "res://battle/board/board_projection.gdshaderinc"
uniform sampler2D water_field : filter_nearest, repeat_disable;
uniform bool water_enabled = true;
uniform float clock = 0.;
// 深浅过渡的距离，单位为原生画面像素。
uniform float depth_pixels : hint_range(3.,24.) = 18.;
uniform float flow_speed : hint_range(0.,2.) = .65;
// 原地块纹理在水底的保留比例，0 为旧沙底、1 为完整原地表。
uniform float ground_visibility : hint_range(0.,1.) = 1.;
// 水色覆盖率；独立于蓝色本身，越低越能看清水底。深处使用此上限。
uniform float water_opacity : hint_range(0.,1.) = .14;
// 双相流纹循环秒数；两次采样交接，循环时不突然跳回。
uniform float flow_cycle_seconds : hint_range(2.,20.) = 4.;
// 水纹仅轻微调制底色亮度，不叠加亮色笔触。
uniform float ripple_strength : hint_range(0.,.2) = .08;

float water_hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float water_noise(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(water_hash(i),water_hash(i+vec2(1,0)),f.x),mix(water_hash(i+vec2(0,1)),water_hash(i+vec2(1,1)),f.x),f.y);
}
vec3 shade_water_with_shore(vec3 land,vec2 pixel,vec2 uv,vec3 shore_sand,float shore_weight){
 vec2 fp=board_field_uv(pixel);
 if(!water_enabled || any(lessThan(fp,vec2(0.))) || any(greaterThanEqual(fp,vec2(1.)))) return land;
 vec3 field=texture(water_field,fp).rgb;
 float distance=field.g*24.;
 if(field.r<.5){
  // 一至两像素湿岸，透明地融合回原有泥草，不盖一整圈白边。
  float bank=1.-smoothstep(.5,2.5,field.b*8.);
  return mix(land,land*vec3(.72,.76,.68),bank*.65*(1.-shore_weight));
 }
 float depth=smoothstep(0.,depth_pixels,distance);
 float t=clock*flow_speed;
 // 用调用方已计算好的地块作为水底，保留泥草/铺砖/沙纹的实际分布。
 // 蓝色水层叠在水底上：近岸更透，中心仍可隐约辨认纹理。
 vec3 bottom=mix(texture(dirt_tex,uv).rgb,land,ground_visibility);
 // 保留明暗结构；削弱水底草色，避免整片水偏绿。不是把底面压成深色。
 float bottom_value=dot(bottom,vec3(.299,.587,.114));
 bottom_value=clamp((bottom_value-.42)*1.35+.42,0.,1.);
 vec3 submerged=bottom_value*vec3(.48,.84,1.22);
 submerged+=(bottom-vec3(dot(bottom,vec3(.299,.587,.114))))*.18;
 // 2D 岸距近似浅深，不冒充原作的屏幕深度重建。保留水底自身明暗。
 float opacity=water_opacity*mix(.55,1.,depth);
 vec3 water=mix(submerged,vec3(.08,.34,.58),opacity);
 // 沿用本文件的平滑噪声，拉成长条并斜置；双相采样避免 UV 重置跳变。
 vec2 flow_uv=vec2(pixel.x*.035+pixel.y*.018,pixel.y*.14-pixel.x*.07);
 flow_uv.y+=(water_noise(pixel*.045)-.5)*1.1;
 float phase=fract(clock/flow_cycle_seconds);
 float phase_b=fract(phase+.5);
 vec2 travel=vec2(.35,-1.4)*flow_speed*flow_cycle_seconds;
 float flow_a=water_noise(flow_uv-travel*(phase-.5));
 float flow_b=water_noise(flow_uv-travel*(phase_b-.5));
 float wave=mix(flow_a,flow_b,abs(phase-.5)*2.);
 // 连续、居中的弱明暗调制，去掉阈值挑出的亮条纹，水底保持主体。
 float breakup=water_noise(pixel*.055+vec2(t*.18,0.));
 float surface_weight=smoothstep(0.,4.,distance);
 water*=1.+(wave-.5)*ripple_strength*mix(.45,1.,breakup)*surface_weight;
 // 安静池水：窄、断续的岸边反光，不添加海浪或焦散。
 float edge=(1.-smoothstep(1.,2.8,abs(distance-1.5)))*smoothstep(.43,.70,water_noise(pixel*.12+vec2(t*.09,0.)));
 water=mix(water,vec3(.47,.63,.67),edge*.38);
 // 同一沙纹延伸入浅水；近岸轻透色，向水内部回到原有水色。
 float sand_bottom=shore_weight*(1.-smoothstep(0.,10.,distance));
 vec3 shallow=mix(shore_sand*vec3(.94,1.,.97),water,smoothstep(0.,10.,distance));
 water=mix(water,shallow,sand_bottom);
 return water;
}

// 无沙岸调用方共用同一水面实现。
vec3 shade_water(vec3 land,vec2 pixel,vec2 uv){
 return shade_water_with_shore(land,pixel,uv,vec3(0.),0.);
}
