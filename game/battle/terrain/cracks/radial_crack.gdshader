shader_type canvas_item;
render_mode unshaded;
uniform float growth = 0.0;
uniform float opacity = 1.0;
uniform float seed = 1.0;
varying vec2 local_pixel;
void vertex(){local_pixel=VERTEX;}
float hash(float n){return fract(sin(n*127.1+seed*311.7)*43758.5453);}
float segment(vec2 p,vec2 a,vec2 b){
 vec2 v=b-a; return length(p-a-v*clamp(dot(p-a,v)/max(dot(v,v),0.0001),0.0,1.0));
}
float crack(vec2 screen){
 // 单格48x24，先对齐屏幕像素，再逆等轴投影。
 vec2 p=vec2(screen.x/48.0+screen.y/24.0,-screen.x/48.0+screen.y/24.0);
 if(max(abs(p.x),abs(p.y))>0.455 || growth<=0.0){return 0.0;}
 float mask=0.0;
 for(int arm=0;arm<5;arm++){
  float n=float(arm);
  float angle=n*1.256637+hash(n+3.0)*0.55;
  vec2 direction=vec2(cos(angle),sin(angle));
  vec2 side=vec2(-direction.y,direction.x);
  float reach=0.32+hash(n+7.0)*0.17;
  vec2 start=vec2(0.0);
  for(int part=1;part<=4;part++){
   float t=float(part)/4.0;
   vec2 end=direction*(reach*t)+side*((hash(n*9.0+float(part)+20.0)-0.5)*0.10*t);
   float visible=clamp((growth-(t-0.25))*4.0,0.0,1.0);
   vec2 tip=mix(start,end,visible);
   float width=mix(0.040,0.025,t);
   if(visible>0.0){mask=max(mask,1.0-step(width,segment(p,start,tip)));}
   if(part==2 && arm%2==0 && growth>0.64){
    vec2 branch=end+direction*0.10+side*(0.10+hash(n+42.0)*0.05);
    mask=max(mask,1.0-step(0.023,segment(p,end,mix(end,branch,clamp((growth-0.64)/0.36,0.0,1.0)))));
   }
   start=end;
  }
 }
 return mask;
}
void fragment(){
 vec2 p=floor(local_pixel)+0.5;
 float m=crack(p);
 float edge=crack(p-vec2(0.0,1.0))*(1.0-m);
 // 局部崩口亮边，不沿整条裂纹描亮。
 edge*=step(0.40,hash(floor(p.x/3.0)+floor(p.y/2.0)*17.0));
 COLOR=vec4(mix(vec3(0.49,0.39,0.23),vec3(0.16,0.115,0.065),m),max(m,edge*0.70)*opacity);
}
