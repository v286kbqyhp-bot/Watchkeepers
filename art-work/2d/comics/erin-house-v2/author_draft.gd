extends Node
const ROOT := "/Users/a488/Documents/ChatGPT/16days"
const WORK := ROOT + "/art-work/2d/comics/erin-house-v2"
const SOURCE := ROOT + "/art-work/2d/comics/erin-house-dialogue-20261205"
const ASSETS := ROOT + "/art-library/sources/2d/comics/erin-house-backgrounds"
const SIZE := Vector2i(1366,1024)
const INK := Color("171c1b")
const ROBE := Color("34383d")
const SKIN := Color("eee8da")
const WHITE := Color("f0f0e7")
const HAIR := Color("cbbd9d")
var entries: Array = []
var panels: Array = []
var checks: Array[String] = []
var font: FontFile
var fallback: FontFile

func _ready() -> void:
	run.call_deferred()

func blank() -> Image:
	return Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)

func rect(x:int,y:int,w:int,h:int) -> Rect2i:
	return Rect2i(x/2,y/2,w/2,h/2)

func add(p:int,name_:String,im:Image) -> void:
	entries.append({"panel":p,"name":name_,"image":im})

# Scanline masks follow the author's silhouette, beneath unchanged source strokes.
func polygon(im:Image,points:Array,color:Color) -> void:
	var pts: Array[Vector2] = []
	for a in points:pts.append(Vector2(a[0],a[1])*0.5)
	var min_y:float=pts[0].y;var max_y:float=min_y
	for p in pts:min_y=minf(min_y,p.y);max_y=maxf(max_y,p.y)
	for y in range(maxi(0,int(floor(min_y))),mini(SIZE.y,int(ceil(max_y)))):
		var cuts:Array[float]=[];var scan:float=y+0.5
		for i in pts.size():
			var a:=pts[i];var b:=pts[(i+1)%pts.size()]
			if (a.y<=scan and b.y>scan) or (b.y<=scan and a.y>scan):cuts.append(a.x+(scan-a.y)*(b.x-a.x)/(b.y-a.y))
		cuts.sort()
		for i in range(0,cuts.size()-1,2):
			var x1:=maxi(0,int(ceil(cuts[i]-0.5)));var x2:=mini(SIZE.x,int(ceil(cuts[i+1]-0.5)))
			if x2>x1:im.fill_rect(Rect2i(x1,y,x2-x1,1),color)

func source_layer(k:int,clip:Rect2i=Rect2i()) -> Image:
	var im:=Image.load_from_file(SOURCE+"/source-layers/layer-%02d.png"%k);im.convert(Image.FORMAT_RGBA8)
	if clip.has_area():
		var out:=Image.create(2732,2048,false,Image.FORMAT_RGBA8);out.blit_rect(im,clip,clip.position);im=out
	im.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_LANCZOS)
	return im

func photo(name_:String,path:String,region:Rect2i,target:Rect2i,p:int,wash:float=0.16) -> void:
	var original:=Image.load_from_file(path)
	if original==null:checks.append("Missing background: "+path);return
	original.convert(Image.FORMAT_RGBA8)
	# Remove a modern switch using the adjacent wall of the same photograph.
	if path.ends_with("erin-room.jpg"):
		original.blit_rect(original.get_region(Rect2i(3200,1980,130,220)),Rect2i(0,0,130,220),Vector2i(3200,2260))
	var im:=original.get_region(region)
	# Cover crop with unchanged perspective.
	var factor:=maxf(float(target.size.x)/im.get_width(),float(target.size.y)/im.get_height())
	im.resize(int(ceil(im.get_width()*factor)),int(ceil(im.get_height()*factor)),Image.INTERPOLATE_LANCZOS)
	im=im.get_region(Rect2i((im.get_size()-target.size)/2,target.size))
	# One small down/up pass softens fine photographic grain, then a paper wash.
	im.resize(maxi(1,int(target.size.x*0.8)),maxi(1,int(target.size.y*0.8)),Image.INTERPOLATE_BILINEAR)
	im.resize(target.size.x,target.size.y,Image.INTERPOLATE_BILINEAR)
	for y in im.get_height():
		for x in im.get_width():
			var c:=im.get_pixel(x,y);var l:=c.r*0.2126+c.g*0.7152+c.b*0.0722
			c=Color(l,l,l).lerp(c,0.53)
			c=Color(0.5,0.5,0.5).lerp(c,0.83).lerp(Color("eeeade"),wash);c.a=1
			im.set_pixel(x,y,c)
	var layer:=blank();layer.blit_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),target.position)
	add(p,name_,layer)

func frame(p:int,r:Rect2i) -> void:
	var im:=blank();im.fill_rect(r,INK);add(p,"00／方正底框",im)

func box(im:Image,r:Rect2i,border:int=2) -> void:
	im.fill_rect(r,INK);im.fill_rect(r.grow(-border),Color("fffef9"))

func speech(im:Image,r:Rect2i,tip:Vector2i,side:String="bottom") -> void:
	# A continuous two-pixel boundary, never resampled source sketch edges.
	box(im,r,2)
	var x:=r.position.x*2;var y:=r.position.y*2;var w:=r.size.x*2;var h:=r.size.y*2
	if side=="bottom":
		polygon(im,[[x+w*0.52,y+h-4],[tip.x,tip.y],[x+w*0.65,y+h-4]],INK)
		polygon(im,[[x+w*0.52+6,y+h-6],[tip.x,tip.y-9],[x+w*0.65-6,y+h-6]],Color("fffef9"))
	elif side=="right":
		polygon(im,[[x+w-4,y+h*0.42],[tip.x,tip.y],[x+w-4,y+h*0.62]],INK)
		polygon(im,[[x+w-6,y+h*0.42+7],[tip.x-9,tip.y],[x+w-6,y+h*0.62-7]],Color("fffef9"))
	else:
		polygon(im,[[x+4,y+h*0.46],[tip.x,tip.y],[x+4,y+h*0.64]],INK)
		polygon(im,[[x+6,y+h*0.46+7],[tip.x+9,tip.y],[x+6,y+h*0.64-7]],Color("fffef9"))

func nearest_palette(c:Color,palette:Array[Color]) -> Color:
	var best:=palette[0];var distance:=INF
	for candidate in palette:
		var d:float=(c.r-candidate.r)*(c.r-candidate.r)+(c.g-candidate.g)*(c.g-candidate.g)+(c.b-candidate.b)*(c.b-candidate.b)
		if d<distance:distance=d;best=candidate
	return best

func pixel_finish(e:Dictionary) -> void:
	if e.name.begins_with("最上层文字"):return
	var im:Image=e.image;var line:bool="原稿" in e.name and ("表情" in e.name or "动作" in e.name or "线条" in e.name or "手势" in e.name)
	var background:bool="01／" in e.name
	var actors:bool="出发人物" in e.name
	var shadow:bool="接触阴影" in e.name
	var fine_face:bool="艾琳·原稿表情动作" in e.name
	var hard:bool=not background and not line and not actors
	if not fine_face:im.resize(683,512,Image.INTERPOLATE_NEAREST if hard or (background and e.panel==5) else Image.INTERPOLATE_LANCZOS)
	if background and e.panel!=5:
		# One gentle reduction suppresses photographic grain before palette mapping.
		im.resize(342,256,Image.INTERPOLATE_BILINEAR);im.resize(683,512,Image.INTERPOLATE_NEAREST)
	var palette:Array[Color]=[]
	if background and e.panel!=5:
		for value in ["43443f","57564d","65635b","76766c","86877d","999b90","a9aaa0","b7b7ab","c7c8bc","d4d4c9","e5e3d5","5d5344","776751","8e7b60","a99376","beaa8b","d0bd9e","e2cfb4"]:palette.append(Color(value))
	elif background:
		for value in ["b9d4ee","8fb5df","759acf","587eae","3e6385","2d4b65","263e40","334a3a","485b31","62733e","7b813e","1b3030","586164","7c7971","a29b88","654a36","806044","9e7754","ba9167","cfab7d","d0b99a","8e7b6b","e0a34b","f1bd6b"]:palette.append(Color(value))
	elif actors:
		for value in ["202126","303138","414149","59595e","eee9dc","d8d0bf","b9b09c","938874","e4c797","c4a574","9b805a","b18b61","98734e","79583d","594332","e8c4a0","c9a17a"]:palette.append(Color(value))
	var used:=im.get_used_rect()
	for y in range(used.position.y,used.end.y):
		for x in range(used.position.x,used.end.x):
			var c:=im.get_pixel(x,y)
			if shadow:
				c.a=roundf(c.a*10)/10;im.set_pixel(x,y,c);continue
			if c.a < (0.40 if fine_face else (0.16 if line else 0.5)):im.set_pixel(x,y,Color.TRANSPARENT);continue
			if line:c=INK
			elif not palette.is_empty():c=nearest_palette(c,palette)
			elif background:
				c.r=roundf(c.r*15)/15;c.g=roundf(c.g*15)/15;c.b=roundf(c.b*15)/15
			c.a=1.0;im.set_pixel(x,y,c)
	if not fine_face:im.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_NEAREST)
	e.image=im

func contact(p:int,center:Vector2,radius:Vector2) -> void:
	var im:=blank();var c:=center*0.5;var r:=radius*0.5
	for y in range(int(c.y-r.y),int(c.y+r.y)+1):
		for x in range(int(c.x-r.x),int(c.x+r.x)+1):
			var distance:=Vector2((x-c.x)/r.x,(y-c.y)/r.y).length()
			if distance<1 and x>=0 and y>=0 and x<SIZE.x and y<SIZE.y:im.set_pixel(x,y,Color(0.12,0.11,0.10,(1-distance)*0.38))
	add(p,"01b／脚底接触阴影",im)

func text_layer(p:int,name_:String,value:String,pos:Vector2,zoom:int,bounds:Rect2i) -> void:
	var vp:=SubViewport.new();vp.size=SIZE;vp.transparent_bg=true;vp.disable_3d=true;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;add_child(vp)
	var label:=Label.new();label.text=value;label.position=pos*0.5;label.scale=Vector2(zoom,zoom)
	label.add_theme_font_override("font",font);label.add_theme_font_size_override("font_size",12)
	label.add_theme_color_override("font_color",INK);label.add_theme_constant_override("line_spacing",1)
	label.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;vp.add_child(label)
	for c in value:
		if c!="\n" and not font.has_char(c.unicode_at(0)) and not fallback.has_char(c.unicode_at(0)):checks.append("Missing glyph: "+c)
	await get_tree().process_frame;RenderingServer.force_draw()
	var im:=vp.get_texture().get_image();im.convert(Image.FORMAT_RGBA8)
	if not bounds.encloses(im.get_used_rect()):checks.append("Text outside bounds: "+name_+str(im.get_used_rect()))
	add(p,"最上层文字／"+name_,im);vp.queue_free()

func build_baron() -> void:
	frame(1,rect(34,40,644,770))
	photo("01／男爵府·照片滤镜",ASSETS+"/baron-room.jpg",Rect2i(0,100,3300,3200),rect(42,48,628,754),1)
	var fill:=blank()
	polygon(fill,[[42,448],[125,419],[139,421],[157,477],[194,506],[245,524],[279,520],[319,492],[337,463],[386,484],[428,511],[452,541],[481,610],[500,672],[511,743],[549,803],[43,803]],ROBE)
	polygon(fill,[[138,386],[137,331],[143,319],[155,327],[157,300],[170,246],[184,217],[207,207],[275,201],[307,208],[331,236],[344,269],[350,304],[355,343],[365,344],[367,355],[356,376],[350,421],[337,462],[317,492],[279,519],[247,524],[219,517],[184,501],[166,483],[151,447]],SKIN)
	add(1,"02／男爵·黑马褂与惨白肤色",fill)
	add(1,"03／男爵·原稿表情动作",source_layer(6))
	var bubble:=blank();box(bubble,rect(392,170,260,310),2)
	polygon(bubble,[[392,354],[369,381],[397,377]],INK);polygon(bubble,[[395,357],[375,378],[397,374]],Color("fffef9"))
	box(bubble,rect(112,70,400,88),2);add(1,"04／台词框与地点框",bubble)
	await text_layer(1,"地点","男爵府",Vector2(216,92),2,rect(112,70,400,88))
	await text_layer(1,"①男爵","国王交给了我\n一项任务，要派人\n前往东部边境，\n采集地精领地上\n的水晶。\n你可有合适的人选？",Vector2(416,206),1,rect(400,190,246,270))

func build_recommendation() -> void:
	frame(2,rect(546,554,812,560))
	photo("01／男爵府·同室远景",ASSETS+"/baron-room.jpg",Rect2i(900,1200,3500,2400),rect(552,560,800,548),2)
	contact(2,Vector2(1116,1040),Vector2(92,22))
	var fill:=blank()
	polygon(fill,[[793,710],[812,685],[833,689],[873,687],[900,695],[913,715],[928,751],[939,800],[940,860],[950,892],[784,892],[797,857]],ROBE)
	polygon(fill,[[817,646],[826,630],[848,626],[868,629],[877,648],[877,677],[867,691],[835,694],[818,682]],SKIN)
	polygon(fill,[[1046,766],[1073,759],[1107,756],[1135,746],[1145,775],[1162,848],[1174,926],[1184,970],[1178,990],[1141,1022],[1102,1037],[1052,1024],[1041,965],[1033,933],[1042,850]],ROBE)
	polygon(fill,[[1051,684],[1072,677],[1100,685],[1118,697],[1128,744],[1115,762],[1061,756],[1049,743]],Color("292d32"))
	add(2,"02／两人底色",fill);add(2,"03／两人原稿线条",source_layer(8))
	var bubble:=blank();speech(bubble,rect(966,236,258,378),Vector2i(1090,644));box(bubble,rect(606,880,338,188),2);add(2,"04／③干净对白框与②身份框",bubble)
	await text_layer(2,"②姓名","希尔",Vector2(730,916),2,rect(610,890,330,170))
	await text_layer(2,"②身份","哈克南良男爵的手下",Vector2(660,1000),1,rect(610,890,330,170))
	await text_layer(2,"③推荐艾琳","洛萨特家的女儿\n艾琳，还被软禁\n在他们的宅邸里。\n她出身魔法世家，\n也懂得魔法，\n应该是个不错\n的人选。",Vector2(1010,307),1,rect(1000,290,210,290))

func build_house() -> void:
	frame(3,rect(50,1178,1242,766))
	photo("01／洛萨特宅邸·照片滤镜",ASSETS+"/erin-room.jpg",Rect2i(1750,2100,3000,1540),rect(58,1186,1226,750),3,0.14)
	contact(3,Vector2(958,1910),Vector2(255,32))
	var fill:=blank()
	polygon(fill,[[187,1937],[205,1786],[238,1618],[257,1500],[280,1464],[270,1438],[281,1424],[310,1421],[317,1436],[317,1363],[328,1306],[344,1275],[382,1252],[434,1236],[453,1262],[491,1283],[510,1309],[519,1351],[508,1401],[487,1434],[480,1441],[548,1458],[563,1479],[582,1499],[558,1519],[553,1550],[556,1664],[557,1798],[566,1937]],ROBE)
	add(3,"02／希尔·黑色帽兜长袍",fill)
	fill=blank()
	polygon(fill,[[709,1857],[725,1869],[769,1874],[812,1871],[841,1879],[860,1898],[891,1907],[939,1916],[981,1915],[1012,1912],[1069,1923],[1112,1928],[1144,1915],[1164,1914],[1168,1905],[1159,1894],[1144,1891],[1138,1875],[1140,1847],[1136,1800],[1138,1786],[1129,1757],[1117,1739],[1116,1712],[1111,1671],[1100,1641],[1095,1592],[1101,1575],[1097,1561],[1085,1548],[1062,1536],[1059,1520],[1052,1494],[1045,1466],[1030,1450],[1009,1446],[990,1451],[977,1475],[971,1501],[953,1521],[935,1544],[917,1566],[913,1582],[919,1602],[912,1641],[911,1685],[906,1722],[893,1760],[873,1791],[855,1810],[825,1825],[778,1848]],WHITE)
	polygon(fill,[[969,1501],[978,1474],[991,1456],[1009,1451],[1027,1454],[1043,1473],[1053,1501],[1053,1516],[1035,1508],[1022,1491],[1016,1476],[999,1479],[988,1495],[987,1521],[972,1549],[960,1576],[943,1605],[926,1632],[911,1651],[921,1613],[932,1584],[937,1551],[953,1524]],HAIR)
	polygon(fill,[[990,1500],[998,1480],[1016,1477],[1028,1499],[1043,1509],[1041,1527],[1031,1545],[1016,1551],[1005,1547],[992,1534],[986,1517]],SKIN)
	polygon(fill,[[1115,1800],[1136,1792],[1137,1822],[1140,1846],[1135,1858],[1129,1834],[1121,1820]],SKIN)
	polygon(fill,[[950,1764],[967,1753],[980,1776],[982,1785],[968,1790],[959,1785]],SKIN)
	add(3,"03／艾琳·原参考白袍浅金发底色",fill)
	add(3,"04／希尔·原稿动作",source_layer(11));add(3,"05／艾琳·原稿表情动作",source_layer(10))
	var bubble:=blank()
	speech(bubble,rect(674,1212,464,200),Vector2i(638,1316),"left")
	speech(bubble,rect(610,1490,248,202),Vector2i(894,1580),"right")
	add(3,"06／④⑤清理后的像素对白框",bubble)
	await text_layer(3,"④希尔安排采集","洛萨特小姐，困在这宅子里这么久，\n也该出去透透气了。男爵安排你\n去东境，采集地精领地上的水晶。",Vector2(710,1250),1,rect(690,1220,430,178))
	await text_layer(3,"⑤艾琳答应","既然是男爵\n的安排，\n我去便是。",Vector2(652,1537),1,rect(626,1510,210,170))

func build_thought() -> void:
	frame(4,rect(1402,64,1270,806))
	photo("01／洛萨特宅邸·同室近景",ASSETS+"/erin-room.jpg",Rect2i(850,400,4500,3000),rect(1418,80,1238,770),4,0.16)
	var fill:=blank()
	# Silhouette includes the original hand in front of her chin.
	polygon(fill,[[1410,124],[1449,92],[1480,95],[1535,88],[1605,120],[1637,147],[1686,154],[1715,158],[1748,183],[1767,221],[1772,263],[1761,318],[1754,376],[1757,411],[1775,430],[1788,449],[1783,467],[1762,484],[1764,506],[1771,519],[1769,534],[1753,554],[1730,582],[1756,584],[1810,608],[1859,651],[1889,687],[1903,729],[1907,782],[1901,817],[1888,852],[1412,852],[1450,774],[1472,682],[1475,627],[1463,563],[1449,487],[1443,426],[1442,374],[1452,335]],HAIR)
	polygon(fill,[[1518,244],[1543,210],[1573,191],[1619,189],[1658,200],[1694,220],[1728,249],[1740,289],[1742,325],[1743,355],[1737,373],[1744,401],[1759,413],[1775,430],[1788,450],[1782,468],[1761,483],[1764,508],[1771,520],[1768,534],[1755,551],[1733,579],[1697,569],[1645,562],[1595,561],[1542,568],[1501,572],[1518,518],[1522,466],[1508,418],[1501,365],[1501,310],[1506,268]],SKIN)
	polygon(fill,[[1542,568],[1580,561],[1652,563],[1700,575],[1736,586],[1755,584],[1798,602],[1844,637],[1873,667],[1892,702],[1903,741],[1907,785],[1900,822],[1888,852],[1717,852],[1754,821],[1774,790],[1768,774],[1721,773],[1674,780],[1623,786],[1595,785],[1581,779],[1586,768],[1614,752],[1650,739],[1695,723],[1728,713],[1689,717],[1650,721],[1603,726],[1562,725],[1541,720],[1533,710],[1537,700],[1551,694],[1604,682],[1658,674],[1695,661],[1713,648],[1687,651],[1641,643],[1596,625],[1571,609],[1551,593],[1542,581]],SKIN)
	add(4,"02／艾琳侧脸与手·底色",fill)
	var lines:=source_layer(4);add(4,"03／艾琳原稿侧脸与手势",lines)
	var bubble:=blank();box(bubble,rect(2134,192,388,444),2);add(4,"04／内心独白方框",bubble)
	await text_layer(4,"艾琳内心独白","出去透透气……\n\n只要离开这里，\n就有机会逃走。",Vector2(2180,304),1,rect(2150,220,356,390))

func build_departure() -> void:
	frame(5,rect(1438,960,1268,968))
	var background:=Image.load_from_file(WORK+"/generated/出发背景-宅邸.png");background.convert(Image.FORMAT_RGBA8)
	background.resize(626,476,Image.INTERPOLATE_NEAREST)
	var im:=blank();im.blit_rect(background,Rect2i(0,0,626,476),Vector2i(723,484));add(5,"01／山路出发·像素背景",im)
	var actors:=Image.load_from_file(WORK+"/generated/希尔与骑马艾琳-生成原图.png");actors.convert(Image.FORMAT_RGBA8)
	for y in actors.get_height():
		for x in actors.get_width():
			var c:=actors.get_pixel(x,y)
			if c.a<0.5:actors.set_pixel(x,y,Color.TRANSPARENT)
	actors=actors.get_region(actors.get_used_rect())
	actors.resize(448,270,Image.INTERPOLATE_LANCZOS)
	# The horse and guide occupy separate native layers for later motion.
	var horse:=actors.get_region(Rect2i(0,0,293,270));var guide:=actors.get_region(Rect2i(293,0,155,270))
	contact(5,Vector2(2000,1800),Vector2(280,18));contact(5,Vector2(2460,1800),Vector2(95,16))
	im=blank();im.blit_rect(horse,Rect2i(Vector2i.ZERO,horse.get_size()),Vector2i(860,630));add(5,"02／出发人物·艾琳骑马",im)
	im=blank();im.blit_rect(guide,Rect2i(Vector2i.ZERO,guide.get_size()),Vector2i(1153,630));add(5,"03／出发人物·希尔带队",im)
	var bubble:=blank();box(bubble,rect(1490,1004,240,116),2);add(5,"02／出发文字底框",bubble)
	await text_layer(5,"出发","出发",Vector2(1560,1034),2,rect(1490,1004,240,116))

func save_document(items:Array,name_:String,path:String,size_:Vector2i,origin:Vector2i=Vector2i.ZERO) -> Project:
	var doc:=Project.new([],name_,size_);var frame_:=Frame.new()
	for e in items:
		var layer:=PixelLayer.new(doc,e.name);layer.index=doc.layers.size();doc.layers.append(layer)
		var im:Image=e.image
		if size_!=SIZE:im=im.get_region(Rect2i(origin,size_))
		frame_.cels.append(layer.new_cel_from_image(im))
	doc.frames.append(frame_);doc.include_blended_images=true;Global.projects.append(doc);Global.current_project_index=Global.projects.size()-1
	if not OpenSave.save_pxo_file(path,false,doc):checks.append("Save failed: "+path)
	return doc

func run() -> void:
	await get_tree().create_timer(1).timeout
	font=FontFile.new();font.load_dynamic_font(ROOT+"/art-library/sources/2d/fonts/ark-pixel-font-12px/extracted/ark-pixel-12px-proportional-zh_hans.ttf")
	fallback=FontFile.new();fallback.load_dynamic_font(ROOT+"/art-library/sources/2d/fonts/fusion-pixel-font-12px/extracted/fusion-pixel-12px-proportional-zh_hans.ttf")
	for f in [font,fallback]:f.antialiasing=TextServer.FONT_ANTIALIASING_NONE;f.hinting=TextServer.HINTING_NONE;f.allow_system_fallback=false
	font.fallbacks=[fallback]
	await build_baron();await build_recommendation();await build_house();await build_thought();await build_departure()
	for e in entries:pixel_finish(e)
	for p in range(1,6):
		var count:=0
		for e in entries:
			if e.panel==p:count+=1
		if count<4:checks.append("Incomplete panel "+str(p))
	var paper:=blank();paper.fill(Color("ffffff"))
	DirAccess.make_dir_recursive_absolute(WORK+"/独立分格")
	paper.save_png(WORK+"/独立分格/纸面.png")
	var master_items:Array=[{"name":"纸面","image":paper}];master_items.append_array(entries)
	var path:=WORK+"/第二篇漫画-像素修订稿.pxo"
	var master:=save_document(master_items,"第二篇漫画 · 像素修订稿",path,SIZE)
	var composite:=master.new_empty_image();DrawingAlgos.blend_layers(composite,master.frames[0],Vector2i.ZERO,master)
	composite.save_png(WORK+"/第二篇漫画-像素修订稿.png")
	# Per-panel documents preserve their own local components, including floating bubbles.
	for p in range(1,6):
		var chosen:Array=[];var bounds:=Rect2i()
		for e in entries:
			if e.panel!=p:continue
			chosen.append(e)
			var used:Rect2i=e.image.get_used_rect();bounds=used if not bounds.has_area() else bounds.merge(used)
		var folder:=WORK+"/独立分格/%02d"%p;DirAccess.make_dir_recursive_absolute(folder)
		var doc:=save_document(chosen,"第二篇 · 第%d格"%p,folder+"/分格.pxo",bounds.size,bounds.position)
		var im:=doc.new_empty_image();DrawingAlgos.blend_layers(im,doc.frames[0],Vector2i.ZERO,doc);im.save_png(folder+"/分格.png")
		var layers:Array=[]
		for i in chosen.size():
			var e:Dictionary=chosen[i];var file_name:="layer-%02d.png"%i
			e.image.get_region(bounds).save_png(folder+"/"+file_name)
			layers.append({"name":e.name,"file":file_name})
		panels.append({"panel":p,"origin":[bounds.position.x,bounds.position.y],"size":[bounds.size.x,bounds.size.y],"layers":layers})
		OpenSave.open_pxo_file(folder+"/分格.pxo",false,true);await get_tree().process_frame
		var panel_read:Project=Global.current_project
		var panel_check:=panel_read.new_empty_image();DrawingAlgos.blend_layers(panel_check,panel_read.frames[0],Vector2i.ZERO,panel_read)
		if panel_check.get_data()!=im.get_data():checks.append("Panel readback mismatch "+str(p))
	OpenSave.open_pxo_file(path,false,true);await get_tree().process_frame
	var read:Project=Global.current_project
	if read.layers.size()!=master_items.size():checks.append("Master layer count changed")
	var again:=read.new_empty_image();DrawingAlgos.blend_layers(again,read.frames[0],Vector2i.ZERO,read)
	if again.get_data()!=composite.get_data():checks.append("Native PXO composite readback mismatch")
	for i in read.layers.size():
		var cel:PixelCel=read.frames[0].cels[i];var im:=blank();im.blit_rect(cel.image,Rect2i(Vector2i.ZERO,cel.image.get_size()),cel.offset)
		if im.get_data()!=(master_items[i].image as Image).get_data():checks.append("Native layer pixel mismatch "+str(i))
	FileAccess.open(WORK+"/分层与检查.json",FileAccess.WRITE).store_string(JSON.stringify({"failures":checks,"size":[SIZE.x,SIZE.y],"master_layers":master_items.size(),"panels":panels,"original_psd_changed":false,"review_only":true},"  "))
	print("COMIC_DRAFT failures=",checks.size()," ",checks)
	get_tree().quit(0 if checks.is_empty() else 1)
