// Adapted from REKIEX, Sandstorm / Fog Shader (Godot 4.X), MIT.
// https://godotshaders.com/shader/sandstorm-fog-shader-godot-4-x/
// Original detail-noise domain warp retained; small drifting patches replace FogVolume.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform sampler2D dust_cells : filter_linear, repeat_disable;
uniform float clock = 0.0;
uniform float fog_speed = 0.12;
// Opacity per patch; total opacity is capped so units remain readable.
uniform float density : hint_range(0.0,1.0) = 0.60;
uniform float max_opacity : hint_range(0.0,1.0) = 0.66;
uniform float cloud_height = 25.0;
uniform vec4 sand_dark : source_color = vec4(0.54,0.43,0.29,1.0);
uniform vec4 sand_light : source_color = vec4(0.81,0.71,0.51,1.0);
varying vec2 world_pos;
void vertex(){ world_pos=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
vec2 patch_hash(vec2 key){
 return fract(sin(vec2(dot(key,vec2(127.1,311.7)),dot(key,vec2(269.5,183.3))))*43758.5453);
}
// Staggered small patches with stable random centers and sizes: no respawn pops.
float patches(vec2 point,float layer,float noise){
 vec2 span=vec2(26.0,17.0);
 vec2 lattice=point/span;
 vec2 base=floor(lattice);
 float coverage=0.0;
 for(int y=-1;y<=1;y++){
  for(int x=-1;x<=1;x++){
   vec2 key=base+vec2(float(x),float(y));
   vec2 random=patch_hash(key+layer*vec2(17.0,43.0));
   vec2 center=(key+vec2(0.25)+random*0.5)*span;
   vec2 radius=vec2(mix(8.0,13.0,random.x),mix(3.5,6.0,random.y));
   vec2 q=point-center;
   q.y+=sin(q.x*0.16+random.x*6.28)*1.1;
   float edge=length(q/radius)+(noise-0.5)*0.5;
   float patch=1.0-smoothstep(0.55,1.15,edge);
   coverage=max(coverage,patch*mix(0.65,1.0,random.y));
  }
 }
 return coverage;
}
void fragment(){
 vec2 p=floor(world_pos)+0.5;
 vec3 accumulated=vec3(0.0);
 float opacity=0.0;
 for(int i=0;i<6;i++){
  float layer=float(i)/5.0;
  vec2 ground=p+vec2(0.0,layer*cloud_height);
  vec2 delta=ground-vec2(320.0,80.0);
  vec2 cell=vec2(delta.x/24.0+delta.y/12.0,-delta.x/24.0+delta.y/12.0)*0.5;
  float region=texture(dust_cells,(cell+vec2(2.5))/12.0).r;
  vec2 uv=ground*vec2(0.006,0.012)+vec2(layer*0.16,layer*0.11);
  vec2 move_uv=vec2(1.0,0.18)*clock*fog_speed*(0.65+layer*0.8);
  float detail_noise=texture(noise_tex,uv+move_uv*0.5).r;
  float noise=texture(noise_tex,uv+move_uv+detail_noise*0.7).r;
  float border=smoothstep(0.08,0.68,region-(noise-0.5)*0.10);
  vec2 drift=vec2(1.0,0.14)*clock*fog_speed*(34.0+layer*30.0);
  vec2 patch_point=p+drift+vec2(layer*57.0,layer*31.0);
  float a=border*patches(patch_point,float(i),noise)*density;
  vec3 col=mix(sand_dark.rgb,sand_light.rgb,clamp(noise*0.7+layer*0.35,0.0,1.0));
  accumulated=col*a+accumulated*(1.0-a);
  opacity=a+opacity*(1.0-a);
 }
 COLOR=vec4(accumulated/max(opacity,0.001),min(opacity,max_opacity));
}
