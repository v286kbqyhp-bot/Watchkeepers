uniform sampler2D water_field : filter_nearest, repeat_disable;
uniform bool water_enabled = true;
uniform float clock = 0.;
// 深浅过渡的距离，单位为原生画面像素。
uniform float depth_pixels : hint_range(3.,24.) = 18.;
uniform float flow_speed : hint_range(0.,2.) = .3;

float water_hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float water_noise(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(water_hash(i),water_hash(i+vec2(1,0)),f.x),mix(water_hash(i+vec2(0,1)),water_hash(i+vec2(1,1)),f.x),f.y);
}
vec3 shade_water_with_shore(vec3 land,vec2 pixel,vec2 uv,vec3 shore_sand,float shore_weight){
 vec2 fp=(pixel-vec2(128.,68.))/vec2(384.,192.);
 if(!water_enabled || any(lessThan(fp,vec2(0.))) || any(greaterThanEqual(fp,vec2(1.)))) return land;
 vec3 field=texture(water_field,fp).rgb;
 float distance=field.g*24.;
 if(field.r<.5){
  // 一至两像素湿岸，透明地融合回原有泥草，不盖一整圈白边。
  float bank=1.-smoothstep(.5,2.5,field.b*8.);
  return mix(land,land*vec3(.72,.76,.68),bank*.65*(1.-shore_weight));
 }
 float depth=smoothstep(0.,depth_pixels,distance);
 depth=floor(depth*7.+.5)/7.;
 float t=clock*flow_speed;
 vec2 wobble=vec2(sin(pixel.y*.19+t),cos(pixel.x*.14-t))*.002;
 vec3 dirt=texture(dirt_tex,uv+wobble).rgb;
 float grain=water_noise(pixel*.18);
 vec3 sand=mix(vec3(.57,.53,.37),dirt,.25);
 // 稀疏的水底小石子，随水深降低可见度。
 vec2 rock_uv=pixel/7.; vec2 id=floor(rock_uv); vec2 f=fract(rock_uv);
 vec2 center=vec2(.25+water_hash(id)*.5,.25+water_hash(id+19.)*.5);
 float pebble=(1.-smoothstep(.13,.23,length((f-center)*vec2(.8,1.3))))*step(.69,water_hash(id+43.));
 sand=mix(sand,vec3(.68,.65,.49),pebble*.65);
 vec3 water=mix(sand*vec3(.72,.94,.90),vec3(.15,.40,.40),.24+depth*.52);
 water+=(grain-.5)*.028;
 float swell=water_noise(pixel*vec2(.055,.12)+vec2(t*.15,-t*.10));
 water+=(swell-.5)*.023;
 float ridge=sin(pixel.y*.64+water_noise(pixel*.07+vec2(t*.12,0.))*5.+t*1.8);
 float glint=smoothstep(.94,1.,ridge)*smoothstep(.56,.76,swell);
 water+=vec3(.14,.22,.20)*glint*mix(.35,1.,depth);
 // 安静池水：窄、断续的岸边反光，不添加海浪或焦散。
 float edge=(1.-smoothstep(1.,2.8,abs(distance-1.5)))*smoothstep(.43,.70,water_noise(pixel*.12+vec2(t*.09,0.)));
 water=mix(water,vec3(.51,.62,.49),edge*.38);
 // 同一沙纹延伸入浅水；近岸轻透色，向水内部回到原有水色。
 float sand_bottom=shore_weight*(1.-smoothstep(0.,10.,distance));
 vec3 shallow=mix(shore_sand*vec3(.94,1.,.97),water,smoothstep(0.,10.,distance));
 water=mix(water,shallow,sand_bottom);
 return water;
}

// 原水面入口保持零沙岸权重，已认可的独立水样外观不变。
vec3 shade_water(vec3 land,vec2 pixel,vec2 uv){
 return shade_water_with_shore(land,pixel,uv,vec3(0.),0.);
}
