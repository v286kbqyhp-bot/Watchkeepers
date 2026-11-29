shader_type canvas_item;
render_mode unshaded;
// 独立研究样片：原创程序纹理，不包含沉星之序的贴图或 shader 字节码。
// layer_count: 1 土地；2 草土混合；3 石板；4 格界；5 接缝苔藓。
uniform int layer_count = 5;
uniform float grid_strength : hint_range(0., 1.) = 0.45;
uniform vec2 canvas_size = vec2(640., 360.);
uniform vec2 origin = vec2(320., 185.);
uniform vec2 half_cell = vec2(32.,16.);
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 a=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+vec2(1,1)),f.x),f.y);}
void fragment(){
 vec2 px=floor(UV*canvas_size)+.5;
 vec2 d=px-origin;
 vec2 p=vec2(d.x/half_cell.x+d.y/half_cell.y,-d.x/half_cell.x+d.y/half_cell.y)*.5;
 float broad=noise(p*.7)*.7+noise(p*1.8)*.3;
 float fine=noise(p*9.);
 float band=floor((broad*.8+fine*.2)*5.)/5.;
 vec3 soil=mix(vec3(.29,.26,.19),vec3(.57,.50,.34),band);
 vec3 col=soil;
 float edge=max(abs(p.x),abs(p.y));
 float gm=smoothstep(.40,.63,noise(p*.85+vec2(5,2))+.15*smoothstep(1.4,3.4,edge));
 gm=floor(gm*4.)/4.;
 vec3 grass=mix(vec3(.19,.29,.22),vec3(.43,.50,.29),floor((broad*.6+fine*.4)*4.)/4.);
 if(layer_count>=2)col=mix(col,grass,gm);
 // 石板仅覆盖局部道路，缺角与泥土覆盖由独立遮罩决定。
 vec2 id=floor(p+2.);vec2 local=fract(p+2.)-.5;
 float chosen=step(.25,hash(id+4.))*step(abs(id.x-1.5),1.51)*step(abs(id.y-1.5),1.51);
 float road=1.-smoothstep(.6,1.35,abs(p.y+.15-p.x*.3));
 float slab=1.-smoothstep(.37,.43,max(abs(local.x),abs(local.y))+.065*noise(p*14.));
 slab*=chosen*step(.3,road)*step(.28,noise(p*3.7+19.));
 if(layer_count>=3){vec3 stone=mix(vec3(.39,.43,.39),vec3(.68,.68,.53),floor((.3+noise(id+8.)*.35+fine*.2)*5.)/5.);col=mix(col,stone,slab);}
 // 逻辑格界与装饰石板独立：4×4 内可读，边缘有植被覆盖和断续变化。
 vec2 e=abs(fract(p+2.)-.5);
 float seam=smoothstep(.462,.493,max(e.x,e.y));
 float inside=step(edge,2.);
 float visibility=.45+.55*step(.36,noise(p*4.1+6.));
 if(layer_count>=4)col=mix(col,vec3(.22,.29,.21),seam*visibility*inside*grid_strength);
 if(layer_count>=5){float moss=step(.43,max(e.x,e.y))*step(.58,noise(p*8.+25.))*inside;col=mix(col,vec3(.34,.43,.25),moss*.55);}
 // 林地延伸到画幅边缘，外围以颜色层次区分，不使用迷雾或底板侧壁。
 col*=1.-.12*smoothstep(2.3,4.7,edge);
 COLOR=vec4(col,1.);
}
