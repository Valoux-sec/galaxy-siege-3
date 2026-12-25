extends Node
## Outil de construction, hors export. Les éléments mobiles restent sur des calques
## distincts. Aucune rasterisation SVG dans la boucle de jeu.
const ART := preload("res://scripts/hangar/module_art.gd")
const EQ := preload("res://scripts/hangar/equipment.gd")
const OUT := "res://assets/sprites/equipment/"
const S := 156
const EDGE := "#050c20"
const INK := "#0b172b"
const STEEL := "url(#steel)"
const COLOR := "url(#armor)"
const PIPE := "url(#pipe)"
const HOT := "url(#light)"
const WHITE := "#ecffff"
const GOLD := "#ffbc54"
const GUNS := [10,15,35,36,50,60,61,62]

## Dessiné en 52 unités. L'axe du tir est +X. Chaque bouche s'arrête à 42,
## avant mise à l'échelle par la distance réelle du canon en jeu.
const ENAMEL := "url(#enamel)"
const CHROME := "url(#chrome)"
const COPPER := "url(#copper)"
const BRASS := "url(#brass)"
const GLASS := "url(#glass)"
const CERAMIC := "url(#ceramic)"
const FUEL := "url(#fuel)"
const BLACK := "#071024"
const LIGHT := "#c9ecff"
const MATERIALS := """<linearGradient id="chrome" x2="0" y2="1">
 <stop stop-color="#132135"/><stop offset=".13" stop-color="#a1bcce"/><stop offset=".28" stop-color="white"/>
 <stop offset=".46" stop-color="#87a6bd"/><stop offset=".52" stop-color="#34506e"/><stop offset=".82" stop-color="#172942"/><stop offset="1" stop-color="#6c92a8"/>
</linearGradient>
<linearGradient id="brass" x2="0" y2="1">
 <stop stop-color="#ab4516"/><stop offset=".2" stop-color="#fff3ac"/><stop offset=".4" stop-color="#ffbf3b"/>
 <stop offset=".65" stop-color="#a03a13"/><stop offset=".9" stop-color="#662319"/><stop offset="1" stop-color="#ffa437"/>
</linearGradient>
<linearGradient id="copper" x2="0" y2="1">
 <stop stop-color="#531435"/><stop offset=".16" stop-color="#ff7030"/><stop offset=".3" stop-color="#fff4b5"/>
 <stop offset=".46" stop-color="#ffad41"/><stop offset=".64" stop-color="#d6451b"/><stop offset=".88" stop-color="#802235"/><stop offset="1" stop-color="#ff8447"/>
</linearGradient>
<linearGradient id="enamel" x2="0" y2="1">
 <stop stop-color="#ffffff"/><stop offset=".12" stop-color="@c"/><stop offset=".43" stop-color="@c"/><stop offset=".52" stop-color="@m"/><stop offset="1" stop-color="@d"/>
</linearGradient>
<linearGradient id="ceramic" x2=".22" y2="1">
 <stop stop-color="white"/><stop offset=".4" stop-color="#e0f6ff"/><stop offset=".44" stop-color="#b5cbe0"/><stop offset="1" stop-color="#45617d"/>
</linearGradient>
<radialGradient id="glass" cx=".40" cy=".35" r=".66">
 <stop stop-color="white"/><stop offset=".19" stop-color="#efffff"/><stop offset=".42" stop-color="@c"/><stop offset=".75" stop-color="@m"/><stop offset="1" stop-color="@d"/>
</radialGradient>
<linearGradient id="fuel" x2="1" y2=".05">
 <stop stop-color="#9f2307"/><stop offset=".15" stop-color="#ff8e0b"/><stop offset=".29" stop-color="#fff592"/>
 <stop offset=".42" stop-color="#ffcf23"/><stop offset=".76" stop-color="#ff8400"/><stop offset="1" stop-color="#b43109"/>
</linearGradient>"""


func _ready() -> void:
	call_deferred("_build")


func _build() -> void:
	if not App.test_mode:
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var cat := ModuleCatalog.new()
	var count := 0
	var points := {}
	for type in cat.type_order:
		var k := int(type)
		var total := cat.max_level_for(k)
		var planes := EQ.planes(k)
		var sheet := Image.create_empty(S*5, S * ceili(total/5.0)*planes, false, Image.FORMAT_RGBA8)
		for level in range(1, total+1):
			var pieces := equipment(k,level)
			assert(pieces.size() == planes)
			for i in range(planes):
				var picture := paint(k, level, pieces[i])
				if picture == null or picture.get_used_rect().get_area() == 0:
					push_error("Image invalide %d / %d / %d" % [k,level,i])
					get_tree().quit(2)
					return
				sheet.blit_rect(picture,Rect2i(0,0,S,S),EQ.corner(k,level,i))
			if k in GUNS:
				var parts := {"R":level,"G":1,"B":1} if k==50 else {}
				var module := cat.make_module(k,level,"store",Vector2i(-1,-1),0,parts)
				var metrics := HangarAssets.source_gun_metrics(module)
				points[k*100+level] = [float(metrics.midPoint),float(metrics.shootPoint)]
			count += 1
		sheet.fix_alpha_edges()
		if sheet.save_png(OUT+"unit_%02d.png"%k) != OK:
			get_tree().quit(3)
			return
	var glows := Image.create_empty(S*5,S*5,false,Image.FORMAT_RGBA8)
	var types := [10,15,35,36,50,15,20,40,30,61]
	for i in range(types.size()):
		var k := int(types[i])
		var body := spark(k,i)
		if i==5:
			body=body.replace(HOT,WHITE).replace("@c","#ffffff")
		var glow := paint(k,7 if i==5 else 1,body)
		glows.blit_rect(glow,Rect2i(0,0,S,S),Vector2i(i%5,i/5)*S)
	# Les traînées évoluées restent dans le même atlas et sont dessinées en une passe.
	for tier in range(1,4):
		var slots:=[10,35,36,50,61]
		for column in range(5):
			var k:int=slots[column]
			var fx:=spark(k,0)
			match k:
				10:fx+=pair(line("M-18 4L-2 2","@c",.7+tier*.28))
				35:fx+=pair(path("M-21 9L-4 3L2 4L-7 7Z",ENAMEL,"@c",.65))
				36:fx+=disc(0,0,6.2+tier*.96,"none","@c",1.3)
				50:fx+=pair(path("M-18 6L-7 2L2 4L-7 6Z",ENAMEL,"@c",.61))
				61:fx+=path("M-16 0L0 -4L3 0L0 4Z",ENAMEL,"@c",.75)+disc(0,0,2.5,WHITE,"none")
			if tier>=2:fx+=line("M-22 0H2",WHITE,1.4)
			if tier>=3:fx+=pair(line("M-18 6L-8 9L0 6","@c",1.35))
			var visual:=paint(k,1+tier*5,fx)
			glows.blit_rect(visual,Rect2i(0,0,S,S),Vector2i(column,1+tier)*S)
	glows.fix_alpha_edges()
	if glows.save_png(OUT+"sparks.png") != OK:
		get_tree().quit(4)
		return
	var f := FileAccess.open(OUT+"points.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(points,"\t",true,true))
	f.close()
	print("EQUIPMENT ",count," modules / ",points.size()," canons fixes")
	get_tree().quit(0 if count==365 else 4)


func paint(k:int, level:int, body:String) -> Image:
	var c := EQ.color(k,level)
	var svg := ART.SVG.replace("</defs>",MATERIALS+"</defs>").replace("@n","52").replace("@h","26")
	var tier := (level-1)/5
	var metal := ["#8da6c0","#6bbced","#e8eefa","#ffbc59","#79fff1","#ff91fe","#ff915c","#fff093"][tier] as String
	svg += '<g stroke-linejoin="round" stroke-linecap="round">' + body + "</g></svg>"
	svg = svg.replace("@c","#"+c.to_html(false)).replace("@d","#"+c.darkened(0.82).to_html(false))
	svg = svg.replace("@m","#"+c.darkened(0.43).to_html(false)).replace("@t",metal)
	var pic := Image.new()
	if pic.load_svg_from_string(svg,3.0) != OK:
		return null
	return pic


func path(d:String, fill:String=STEEL, stroke:String=EDGE, width:float=1.1) -> String:
	return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % [d,fill,stroke,width]


func line(d:String, stroke:String="@c", width:float=1.1) -> String:
	return path(d,"none",stroke,width)


func disc(x:float,y:float,r:float,fill:String,stroke:String=EDGE,w:float=1.0) -> String:
	return '<circle cx="%s" cy="%s" r="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % [x,y,r,fill,stroke,w]


func group(transform:String,body:String) -> String:
	return '<g transform="%s">%s</g>' % [transform,body]


func twin(body:String) -> String:
	return body+group("scale(-1 1)",body)


func pair(body:String) -> String:
	return body+group("scale(1 -1)",body)


func radial(body:String, n:int, angle:float=0.0) -> String:
	var s := ""
	for i in range(n):
		s += group("rotate(%s)"%(angle+360.0*i/n),body)
	return s


func jewel(r:float) -> String:
	return disc(0,0,r+2.6,PIPE)+disc(0,0,r+0.9,INK,"@t",0.6)+disc(0,0,r,HOT,"@c",0.7)+disc(-r*0.23,-r*0.26,r*0.34,WHITE,"none")


func at(x:float,y:float,s:String) -> String:
	return group("translate(%s %s)"%[x,y],s)


func scale_xy(x:float,y:float,s:String) -> String:
	return group("scale(%s %s)"%[x,y],s)


func tube(a:float,b:float,r:float,metal:String=CHROME) -> String:
	return path("M%s %sH%sV%sH%sZ"%[a,-r,b,r,a],metal,EDGE,.94)


func gem(x:float,y:float,r:float) -> String:
	return disc(x,y,r+1.4,PIPE,EDGE,1.1)+disc(x,y,r,GLASS,"@c",.7)+disc(x-r*.32,y-r*.38,r*.22,WHITE,"none")


func equipment(k:int, lv:int) -> Array:
	var t := (lv-1)/5
	var p := (lv-1)%5
	if k<4:
		return [cockpit(k,t,p)]
	if k==5:
		return tank(t,p)
	var socket := collar(k,t)
	if k in GUNS:
		var b := ""
		match k:
			10: b=rifle(t,p)
			15: b=laser(t,p)
			35: b=alien(t,p)
			36: b=plasma(t,p)
			50: b=craft(t,p)
			60: b=railgun(t,p)
			61: b=scatter(t,p)
			62: b=tesla(t,p)
		return [socket,at(-21,0,b),breech(k,t,p)]
	if k==20 or k==40:
		return [socket+shield(k,t,p),rotor(k,t,p)]
	if k==25:
		if lv<4:
			return [socket,drone(lv,false),drone(lv,true)]
		return [socket+magnet(t,p),rotor(k,t,p),disc(0,0,4,HOT)]
	if k==30:
		return [socket,launcher(t,p),missile(t,p)]
	return [socket,ability(k,p)]


func collar(k:int,t:int) -> String:
	# La couronne de fixation est sombre et reste derrière la mécanique.
	var s := disc(0,0,19,BLACK,"#516784",.95)+disc(0,0,15,"#142940","#050d1c",2)
	if k==35:
		return s+radial(path("M-5 -14Q0 -23 6 -17L1 -12Z","@d"),5)
	var lug := path("M-5 -18L-3 -21H4L6 -18L4 -16H-4Z",PIPE)
	lug+=line("M-2 -18.5H2","@c",1.3)
	return s+radial(lug,4,45 if t%2 else 0)


func breech(k:int,t:int,p:int) -> String:
	# Le bloc arrière fait partie de la tourelle et tourne avec elle. Le fût
	# reste indépendant pour son animation de recul.
	var shells := [
		"M-16 -5L-11 -9H1L6 -4V4L1 9H-11L-16 5Z",
		"M-17 0L-12 -11L-4 -9L6 -5V5L-4 9L-12 11Z",
		"M-16 -10L-7 -12L5 -8L7 0L5 8L-7 12L-16 10Z",
		"M-18 -6L-11 -13L2 -12L6 -6L4 0L6 6L2 12L-11 13L-18 6Z",
		"M-18 0L-14 -12L-5 -14L5 -11L8 0L5 11L-5 14L-14 12Z"]
	var hull:String=shells[p]
	var r := mini(t,4)
	var s:=path(hull,PIPE,EDGE,1.55)+scale_xy(.88,.81,path(hull,BLACK,"#283e5b"))
	var cheek := ["M-11 4L-13 9L0 10L5 5L-4 6Z",
		"M-15 3L-18 11L-10 15L5 6L-8 7Z",
		"M-15 6L-14 13L-2 14L7 9L4 6L-6 10Z",
		"M-15 9L-9 16L4 15L11 7L-1 9Z",
		"M-15 5L-18 12L-8 17L6 14L10 6L-2 10Z"]
	var armor := [STEEL,ENAMEL,CERAMIC,BRASS,ENAMEL][r] as String
	match k:
		10:
			# Culasse de fusil, alimentation en laiton et verrou décalé.
			s+=pair(path(cheek[p],armor))
			s+=path("M-14 -4L-9 -7H4L7 -4V4L3 7H-9L-14 4Z",ENAMEL)
			s+=tube(-10,6,3.8,CHROME)+tube(-14,-9,4.7,PIPE)
			for i in range(2+r):
				s+=at(-8+i*2.7,0,tube(-1,1,3.2,BRASS))
			if p%2: s+=at(-4,10,disc(0,0,5.3,PIPE)+disc(0,0,2.7,BRASS))
		15:
			s+=pair(path(cheek[p],CHROME))
			var crystal := ["M-15 0L-6 -6L5 0L-6 6Z","M-15 0L-10 -7L2 -5L7 0L2 5L-10 7Z",
				"M-15 -4L-7 -9L7 0L-7 9L-15 4Z","M-16 0L-9 -9L4 -7L1 0L4 7L-9 9Z",
				"M-17 0L-10 -10L0 -9L8 0L0 9L-10 10Z"]
			s+=path(crystal[p],GLASS,"@c",1.3)+line("M-12 0L-5 -2L5 0L-5 2Z",WHITE,1.2)
			if t>=2:s+=pair(path("M-9 9L-1 13L9 6L-1 8Z",ENAMEL))
		35:
			var claw := ["M-16 0Q-16 13 7 11Q-6 7 -6 2Z","M-17 1Q-19 18 13 8Q0 9 -7 0Z",
				"M-17 0Q-14 18 14 12L0 8L6 5L-7 0Z","M-18 0Q-15 17 2 14L-1 9L13 7L-6 1Z",
				"M-17 1Q-10 24 16 8Q1 13 3 6L-5 0Z"]
			s=pair(path(claw[p],ENAMEL,EDGE,1.45)+line("M-14 4Q-9 11 0 11","#ff9c9b",1))
			s+=path("M-18 0Q-8 -17 7 0Q-8 17 -18 0Z",GLASS,"#551334",2)
			s+=path("M-6 -7Q-1 0 -6 7Q-11 0 -6 -7Z",EDGE,BLACK)+disc(-5,-2,1.5,WHITE,"none")
		36:
			s+=pair(path(cheek[p],ENAMEL))+gem(-6,0,5.2+.65*p)
			s+=at(-6,0,radial(path("M-3 -8L-2 -12L3 -11L4 -7Z",armor),3+r,15*p))
		50:
			s+=pair(path(cheek[p],armor))
			s+=at(-6,0,radial(path("M-4 -5L-2 -11L4 -8L2 -4Z",BRASS),3+t%4,p*36))
			s+=at(-6,0,group("rotate(%s)"%(p*18),path("M0 -7L7 -2L5 6H-5L-7 -2Z",GLASS,"@c")))
		60:
			s+=pair(path(cheek[p],CERAMIC if t<3 else BRASS))
			s+=pair(at(0,6.6,tube(-13,4,2.8,ENAMEL)))
			for i in range(2+p%3):
				s+=line("M%d -3l3 3l-3 3"%(-12+4*i),"@c",1.7)
		61:
			s+=pair(path(cheek[p],armor))
			s+=disc(-5,0,10+p*.72,PIPE)+disc(-5,0,8.5+p*.72,BLACK)
			var slug := disc(0,-6-p*.65,3.2,BRASS)+disc(0,-6-p*.65,1.1,"#fff2a1","none")
			s+=at(-5,0,radial(slug,3+p,180 if p%2==0 else 0))+disc(-5,0,2.6,CHROME)
		62:
			s+=pair(path(cheek[p],COPPER))
			s+=at(-6,0,radial(path("M-3 -7L-5 -13L3 -14L5 -8Z",COPPER),3+p,15*p))
			s+=gem(-6,0,6.1+p*.61)+path("M-4 -7L-11 1H-7L-8 7L-1 -1H-5Z",WHITE,"none")
	return scale_xy(.91+.055*r,.81+.084*r,s)


func rifle(t:int,p:int) -> String:
	# Simple fût, carénage, refroidisseur, frein ajouré, puis batterie rotative.
	var s := ""
	var a := [25,19,23,28,21][p] as int
	var r := 3.3+t*.68
	s+=tube(1,41,r)+tube(2,a,6+t,PIPE)
	match p:
		0:
			s+=tube(29,34,r+1.6,BLACK)+tube(35,41.25,r+1.7)
			s+=path("M5 -6L11 -9H21L25 -5V5L21 9H11L5 6Z",ENAMEL)
			s+=tube(9,22,3.8,PIPE)+line("M10 0H21",WHITE,1.3)
		1:
			s+=pair(path("M3 4H31L25 9L12 12L4 10Z",ENAMEL))
			s+=tube(23,26,6,BLACK)+tube(32,41.2,6,CHROME)
			s+=tube(34,37,6.2,ENAMEL)
			s+=line("M6 -2H22","#ffb456",2.4)
		2:
			s+=tube(5,32,8.5,BLACK)
			for i in range(5): s+=tube(7+i*5,10+i*5,8,CHROME if i%2==0 else COPPER)
			s+=pair(path("M3 6H21L29 10L11 14L3 11Z",ENAMEL))
			s+=tube(33,41.15,5.7,PIPE)+tube(34,37,6.3,BRASS)
		3:
			s+=path("M5 -8H25L32 -5V5L25 8H5Z",ENAMEL)+tube(7,25,4,BLACK)
			s+=line("M10 0H23",GOLD,2.4)
			s+=pair(path("M4 6L20 9L24 15L5 13Z",CHROME))
			s+=path("M26 -6L33 -10H41.35V10H33L26 6Z",CHROME)
			for i in range(2):s+=line("M%d -6v12"%(34+i*4),BLACK,2.3)
		4:
			s+=tube(1,35,11,BLACK)
			s+=pair(at(0,7.3,tube(7,40.5,3.6)))
			s+=tube(4,41.3,3.7,PIPE)
			s+=tube(12,21,12.5,ENAMEL)+tube(29,34,11.8,CHROME)
			s+=line("M15 -8V8",BLACK,2.5)+tube(39,41.2,4.2,BRASS)
	if t>0:
		var shoe := ["","M4 6L23 7L34 11L13 12L4 10Z",
			"M4 7L18 9L23 13L15 17L4 13Z","M2 6L35 11L24 16L7 18L1 14Z"]
		s+=pair(path(shoe[t],CERAMIC if t==2 else ENAMEL)+line("M8 9L17 11",BLACK,2))
		if t==3:s+=pair(at(1,14,tube(3,19,3.7,BRASS)))
	# Les étages supérieurs ont des canons courts dans la simulation.
	# Élargir le chargeur et le frein sans déplacer la sortie du canon.
	if t>0:
		match p:
			0: s+=pair(path("M4 4L23 4L21 11L4 14Z",PIPE))
			1: s+=pair(path("M8 8L30 5L39 10L25 16L8 13Z",ENAMEL)+line("M15 12L31 9",GOLD,2.35))
			2: s+=pair(at(10,12,disc(0,0,5.3,BRASS)+disc(0,0,2.6,BLACK)))
			3: s+=pair(path("M13 5L24 5L32 16L18 19L9 13Z",CERAMIC)+line("M17 11L24 15",BLACK,2.6))
			4: s+=pair(at(0,12,tube(4,38,4,CHROME)+tube(19,28,5,BRASS)))
	return scale_xy(1,.79+t*.102,s)


func laser(t:int,p:int) -> String:
	var s:=tube(1,34,4,BLACK)
	var lens:= [4.1,5.5,3.6,6.4,8.2][p] as float
	var wing:=["M2 3L12 10L23 10L32 5L18 5L11 3Z",
		"M2 3L11 13L30 12L25 6L15 7Z",
		"M4 4L13 11L35 11L41 6L24 6L18 3Z",
		"M1 5L12 15L20 13L17 8L32 11L39 5L21 5L18 2Z",
		"M3 4L12 17L32 16L40 11L24 10L19 5Z"]
	var metal: String = [COPPER,CHROME,CERAMIC,BRASS][t]
	var fork:=path(wing[p],metal,EDGE,1.25)
	if p==2 or p>=4:fork+=line("M14 9L31 8","@c",2)
	if t==1: fork+=path("M2 6L13 14L29 8L16 10Z",ENAMEL)
	if t==2: fork+=path("M6 4L10 15L26 18L22 11L12 8Z",ENAMEL)
	if t==3: fork+=path("M2 7L8 16L17 19L37 15L30 12L18 14Z",ENAMEL)+line("M11 14L18 16L27 15",WHITE,1.5)
	s+=pair(fork)
	if p==1 or p==3:
		s+=path("M3 0L17 -8L32 0L17 8Z",GLASS,"@c")+line("M17 -6L22 0L17 6L12 0Z",WHITE,1.4)
	elif p==2:
		s+=pair(at(0,6,tube(8,36,3.55,ENAMEL)+line("M9 0H37",WHITE,1.65)))
	elif p==4:
		s+=tube(4,26,7.6,ENAMEL)
		for j in range(3):s+=tube(7+7*j,10+7*j,9,metal)
	else:
		s+=tube(8,28,5.1,ENAMEL)+tube(17,21,7,metal)
	s+=line("M3 0H40","@c",4)+line("M3 0H40",WHITE,1.7)
	if p==2:
		s+=path("M26 0L35 -5L41.45 0L35 5Z",GLASS,"@c",.7)
	else:
		s+=gem(40.0-lens,0,lens)
		s+=line("M%s 0H41"%(39-lens),WHITE,1.3)
	return scale_xy(1,.78+.109*t,s)


func alien(t:int,p:int) -> String:
	# Les mandibules changent de profil, d'envergure et d'articulation.
	var jaws := ["M1 3Q10 19 36 4Q17 10 12 1Z",
		"M2 4Q6 16 21 15Q37 14 40 4Q20 15 14 3Z",
		"M0 5Q15 24 31 12L26 11Q37 11 40 5Q29 9 23 5L13 7Z",
		"M2 3Q5 16 18 18L14 12Q31 18 40 3Q31 8 18 4L14 9Z",
		"M0 2Q5 19 25 18L21 15Q37 16 41 4Q25 12 18 6L20 3L13 5Z"]
	var shell:=path(jaws[p],ENAMEL,EDGE,1.45)
	var bone:=["#edacbc","#fff8d5","#abfff2","#ffd089"][t] as String
	if p%2==1:shell+=path("M18 10Q33 12 40 5Q36 16 18 14Z",bone,EDGE,.67)
	if p>=2:shell+=path("M7 6Q13 14 26 10L19 15L9 12Z",bone,EDGE,.78)
	if t>=1:shell+=path("M2 8Q3 18 17 17L10 10Z",COLOR)
	if t>=2:shell+=path("M4 10Q19 22 33 14Q23 19 11 19Z",bone)
	if t==3:shell+=path("M0 9L5 20L14 21L11 14Z",ENAMEL)+disc(9,16,2.5,GLASS)
	var s:=pair(shell)
	var beak := ["M2 -5Q22 -11 41.45 0Q22 11 2 5Z",
		"M0 -4L13 -10L31 -4L41.45 0L31 4L13 10L0 4Z",
		"M3 0Q18 -15 25 -6L41.45 0L25 6Q18 15 3 0Z",
		"M2 0L18 -8L29 -8L41.45 0L29 8L18 8Z",
		"M0 -5Q13 -16 30 -5L41.45 0L30 5Q13 16 0 5Z"]
	s+=path(beak[p],GLASS,"#310d2d",1.3)
	s+=path("M6 0Q20 -5 41 0Q20 5 6 0Z","#fff9d8","@c",.75)
	for j in range(t+1):
		s+=at(6+j*5,0,pair(path("M-3 6Q0 3 6 2L0 7Z","#9e143f","#420e28",.69)))
	if t>0:
		match p:
			0:s+=pair(path("M0 5Q15 23 34 8Q18 13 9 3Z",ENAMEL))
			1:s+=pair(path("M-1 7Q28 27 40 4Q36 23 10 18Z",bone)+gem(9,12,3))
			2:s+=pair(path("M0 4Q12 24 31 16L18 9L22 16Z",ENAMEL)+path("M11 8L31 5L24 11Z",bone))
			3:s+=pair(path("M2 4Q4 19 29 20Q16 14 15 7Z",bone)+gem(15,13,3))
			4:s+=pair(path("M-1 8Q21 27 41 5Q34 16 28 8L22 15Z",ENAMEL)+gem(6,9,3.3))
	return scale_xy(1,.71+.102*t,s)


func plasma(t:int,p:int) -> String:
	var r := 5.7+p*1.25
	var s:=tube(0,27,6,PIPE)
	var jaw:=["M0 4Q15 18 36 5L21 8L17 3Z","M2 2L17 14L31 12L38 6L25 8L12 2Z",
		"M0 2Q22 28 40 6Q27 14 23 7L16 2Z","M3 4L12 17L21 12L32 17L39 8L19 6Z",
		"M3 3Q18 22 38 14L41 8L36 10L17 6Z"]
	s+=pair(path(jaw[p],ENAMEL))
	s+=gem(40-r,0,r)
	for i in range(1+t):
		s+=at(6+i*5,0,path("M-2 -9L3 -7V7L-2 9Z",CHROME))
	if t>=1:s+=pair(path("M2 5L8 16L15 13L22 6L13 10Z",CERAMIC))
	if t>=2:s+=pair(gem(11,12,3.6))
	if t>=3:s+=pair(path("M9 14L16 20L31 16L21 13Z",BRASS))
	return scale_xy(1,.81+.093*t,s)


func craft(t:int,p:int) -> String:
	# Huit architectures d'atelier, cinq types d'émetteurs interchangeables.
	var housings := ["M1 3L10 9L27 6L20 3Z","M3 2L10 10L22 13L38 4L21 8Z",
		"M3 3L10 13L33 13L39 8L14 6Z","M0 4L12 14L20 12L12 5Z",
		"M2 3L11 15H27L35 11L18 9Z","M0 3L14 17L24 14L16 8L33 5Z",
		"M2 5L7 18L24 18L37 12L18 7Z","M2 5Q12 25 41 10L30 8L16 11Z"]
	var s:=pair(path(housings[t],ENAMEL,EDGE,1.45))
	s+=tube(0,29,6,PIPE)
	match p:
		0: s+=tube(9,41.2,4,ENAMEL)+tube(32,36,6,CHROME)
		1: s+=tube(9,41.2,7,CHROME)+tube(25,33,8,BRASS)
		2: s+=pair(at(0,6,tube(10,40.9,3.7,ENAMEL)))+line("M10 0H41",WHITE,2)
		3: s+=path("M2 0L19 -11L41.45 0L19 11Z",GLASS,EDGE,1)+line("M11 0H41",WHITE,1.64)
		4: s+=gem(31,0,9)+tube(9,19,9,ENAMEL)
	if t%2==1:s+=pair(path("M4 2L11 10L23 9L17 5Z",COPPER))
	if t>=3:s+=pair(gem(12,10,3.5))
	if t>=5:s+=pair(path("M7 13L25 17L35 12L22 13Z",CERAMIC))
	return scale_xy(1,.80+.045*t,s)


func railgun(t:int,p:int) -> String:
	# La chambre d'accélération reste ouverte. Deux rails encadrent le trait.
	var rails:=["M2 3H39L41.3 7L35 9H12L3 7Z",
		"M3 4L23 6L41.3 4V10L18 13L4 10Z",
		"M2 3L31 5L39 3L41.3 8L34 12H27L24 9L12 13L3 9Z",
		"M1 4L17 7L41.3 6L36 13L23 16L13 12L4 13Z",
		"M3 3L25 6L37 4L41.3 8L36 15L14 17L5 12Z"]
	var rail:=path(rails[p],CHROME,EDGE,1.15)
	rail+=line("M6 6L20 8L36 7",BLACK,3.8)+line("M6 6L20 8L36 7","@c",1.56)
	if t==1:rail+=path("M6 9L13 15L28 12L34 8L19 12Z",ENAMEL)
	if t==2:rail+=path("M5 8L12 16L30 15L40 10L18 11Z",CERAMIC)
	if t==3:rail+=path("M4 10L13 18H27L39 11L17 12Z",BRASS)+line("M14 15H27",BLACK,2.4)
	if p==1 or p==3:rail+=path("M10 3L16 5L20 13L14 12Z",ENAMEL)
	if p==2 or p==4:rail+=path("M25 6L33 4L30 12L22 14Z",ENAMEL)
	var s:=pair(rail)
	s+=line("M1 0H40","@c",2.4)+line("M1 0H40",WHITE,1)
	if p==1:s+=tube(17,21,11,PIPE)+tube(17,21,3,ENAMEL)
	if p==3:s+=tube(10,15,12,PIPE)+tube(28,32,12,PIPE)+line("M11 0H32",WHITE,2)
	if p==4:s+=pair(at(0,12.5,tube(7,38,2.7,PIPE)+line("M9 0H37","@c",1.6)))
	s+=path("M28 0L34 -2.7L41.45 0L34 2.7Z",WHITE,"@c",.7)
	return scale_xy(1,.75+t*.12,s)


func scatter(t:int,p:int) -> String:
	# Le faisceau de plombs naît dans l'axe du diffuseur. Les chambres
	# latérales s'écartent davantage à mesure que le bloc s'élargit.
	var s:=tube(0,23,10,BLACK)
	var bore:=["M4 -5H24L36 -9H41.15V9H36L24 5H4Z",
		"M6 -7H31L41.2 -4V4L31 7H6Z",
		"M2 -7L23 -9L34 -6H41.2V6H34L23 9L2 7Z",
		"M2 -10H16L29 -5L41.2 -6V6L29 5L16 10H2Z",
		"M1 -8H30L35 -11H41.2V11H35L30 8H1Z"]
	var brass:=BRASS if t%2 else COPPER
	var flare := ["M3 5H14L23 9L9 12L3 10Z",
		"M3 6L30 9L35 14L18 14L3 11Z",
		"M0 4L12 15L25 13L32 7L15 10Z",
		"M1 8L32 8L39 14L16 17L3 13Z",
		"M1 7L12 18L32 17L39 12L31 8Z"]
	s+=pair(path(flare[p],brass))
	if p>0:
		var rot := [0,11,19,10,21][p] as int
		s+=pair(group("rotate(%s)"%rot,at(0,4,tube(4,38,4.7)+tube(27,31,5.25,brass)+tube(37,39,4.85,BLACK))))
	if t>=1:s+=pair(at(0,10+t, tube(4,19+t*3,3.8,brass)))
	if t>=2:s+=pair(path("M2 7L6 17L18 19L25 13L11 12Z",CERAMIC if t==2 else ENAMEL))
	if t>=3:s+=pair(at(0,14,tube(8,24,3.5,CHROME)+tube(15,18,4,BRASS)))
	s+=path(bore[p],CHROME,EDGE,1.34)
	if p in [0,4]:s+=tube(32,38,9+p*.65,brass)+tube(39,41.25,10,PIPE)
	if p==1:s+=tube(9,19,9,brass)+tube(33,38,7.8,PIPE)
	if p==2:s+=tube(8,24,10.5,brass)+tube(33,41.3,7,CHROME)
	if p==3:s+=tube(9,14,11,brass)+tube(25,34,8.5,brass)
	for i in range(2+p%3):s+=line("M%d -4V4"%(11+i*4),INK,2.2)
	return scale_xy(1,.74+.105*t,s)


func tesla(t:int,p:int) -> String:
	# Bobinages en cuivre, noyau violet, électrodes et anneaux de décharge.
	var s:=tube(0,36,3.7,ENAMEL)
	var clamp_arm:=["M2 2L8 9L16 5L11 2Z",
		"M2 3L12 14L22 10L11 7Z","M2 4Q13 24 30 9L13 10Z",
		"M2 3L8 15H25L32 10L17 11Z","M2 3Q10 24 34 14L25 10L12 12Z"]
	var horn:=path(clamp_arm[p],CHROME)
	if t>=1:horn+=path("M2 4L6 15L15 12L9 4Z",ENAMEL)
	if t>=2:horn+=path("M5 10L9 17L18 17L28 11L20 13Z",COPPER)
	if t==3:horn+=path("M3 7L7 18L23 20L34 13L14 15Z",ENAMEL)+line("M10 15L20 18",WHITE,1.4)
	s+=pair(horn)
	var winding := [[8,8,7,6],[6,9,11,7],[11,7,5,9],[7,12,12,7],[12,9,12,9]]
	for i in range(4):
		var r := int(winding[p][i])+t
		s+=at(6+i*5,0,path("M-2 -%sQ0 -%s 2 -%sV%sQ0 %s -2 %sZ"%[r,r+2,r,r,r+2,r],COPPER,EDGE,.72))
	var r := 4.7+p*1.1
	s+=gem(40-r,0,r)
	if p in [1,3]:
		s+=pair(at(32,10+p,gem(0,0,3.85)))+pair(line("M31 0L35 6L30 7L32 12",WHITE,1.25))
	if p==2:s+=pair(path("M21 6L26 14L39 11L33 9L29 10Z",COPPER))
	if p==4:
		s+=pair(path("M20 6Q24 23 41 9Q29 14 26 6Z",COPPER))
		s+=pair(line("M33 1L30 7L36 10L32 15",WHITE,1.3))
	s+=line("M4 0L14 -2L17 2L24 -1L31 0","@c",2.8)
	s+=line("M4 0L14 -2L17 2L24 -1L31 0",WHITE,1.12)
	return scale_xy(1,.81+.088*t,s)


func launcher(t:int,p:int) -> String:
	var pan := ["M-17 4H15L19 8L13 12H-14L-19 9Z",
		"M-18 6L-12 11L7 6L16 9L11 15H-11L-18 11Z",
		"M-18 3L-9 7L8 6L18 12L10 15L-9 16L-20 11Z",
		"M-20 8L-11 5L4 9L13 5L21 12L8 15H-14Z",
		"M-21 7L-12 4L16 8L20 14L9 18H-11L-19 14Z"]
	var rack:=path(pan[p],CHROME,EDGE,1.42)
	rack+=at(0,8+p*.85,tube(-13,10,2.4,BLACK)+line("M-11 0H9","#ffad42",1.23))
	if p%2:rack+=path("M-19 4L-11 6L-9 16L-16 13Z",ENAMEL)
	if p in [2,3]:rack+=path("M4 8L13 4L19 11L14 14L9 12Z",ENAMEL)
	if p==4:rack+=at(0,14,tube(-16,14,4.1,ENAMEL)+tube(-11,6,2.3,PIPE))
	if t==1:rack+=path("M-10 10L-6 15L10 17L16 12L1 11Z",ENAMEL)
	if t==2:rack+=at(0,14,tube(-14,12,4.8,PIPE)+tube(-9,6,4.7,CERAMIC)+tube(5,10,4.9,ENAMEL))
	if t==3:
		rack+=path("M-19 12L-11 20H11L20 13L11 9H-10Z",ENAMEL)
		rack+=at(0,15,tube(-12,10,3.7,CHROME)+tube(-5,5,4,BRASS)+tube(8,13,3.9,BLACK))
		rack+=line("M10 13V17",GOLD,1.9)
	# Le guide central est dégagé pour le chargement. Les joues
	# passent de glissières courtes à des bras blindés articulés.
	if p==1:
		rack+=path("M-13 12L-17 17H2L9 10L0 8Z",CERAMIC)+at(0,13,tube(-11,1,1.3,BLACK))
	if p==2:rack+=at(8,12,gem(0,0,3.2))
	if p==3:rack+=path("M-20 8L-11 7L4 13L-13 20L-18 17Z",ENAMEL)+line("M-15 12L-12 16L-6 14",WHITE,1.7)
	if p==4:rack+=path("M0 9L14 7L18 17L11 19L5 16Z",CHROME)+line("M8 11L13 16",GOLD,2.6)
	if t==1 and p==4:
		rack+=path('M-18 10L-7 12L4 18L-12 21L-19 17Z',ENAMEL)+line('M-14 16L-8 17',WHITE,1.9)
	var length:float=[.80,.94,1.10,.95,1.04][p]
	var width:float=[.86,.97,1.04,.99,1.05][p]
	return tube(-18,17,8,BLACK)+pair(scale_xy(length,width,rack))


func missile(t:int,p:int) -> String:
	# Même silhouette dans le berceau et en vol. Col de tuyère en x = -16.
	var fins:=["M-17 3L-20 9L-13 9L-5 3Z","M-16 3L-21 10L-8 9L-2 2Z",
		"M-15 3L-21 6L-15 12L-6 4Z","M-17 2L-15 11L-11 12L1 4Z",
		"M-17 3L-22 11L-11 10L1 6L-4 3Z"]
	var s:=pair(path(fins[p],ENAMEL,EDGE,.85))
	var nose:=["M3 -5H10L21 0L10 5H3Z","M1 -6H12L21 -1V1L12 6H1Z",
		"M0 -6L11 -5L22 0L11 5L0 6Z","M-1 -6L11 -7L16 -4L22 0L16 4L11 7L-1 6Z",
		"M0 -7L10 -8L22 0L10 8L0 7Z"]
	s+=tube(-18,-12,4.2,BLACK)+tube(-16,8,5.1+p*.38,CERAMIC)
	s+=path(nose[p],ENAMEL,EDGE,1.03)+line("M5 -3H11L15 -1","#fff3bf",1.1)
	s+=tube(-14,-10,5.3+p*.46,CHROME)+tube(-4,-1,5.1+p*.47,COPPER if t<2 else BRASS)
	if t==1:s+=pair(path("M-9 3L-7 9L7 4L0 3Z",CHROME))
	if t==2:s+=pair(at(0,6,tube(-13,2,2.5,CHROME)+path("M2 -3L8 0L2 3Z",ENAMEL)))
	if t==3:
		s+=pair(path("M-16 5L-9 11L5 9L13 3L-2 5Z",CERAMIC))
		s+=pair(at(0,7,tube(-12,4,2.05,BRASS)))
	if p==1:s+=tube(3,6,6.1,PIPE)
	if p==2:s+=pair(path("M-4 3L3 9L11 4L4 3Z",ENAMEL))
	if p==3:s+=gem(8,0,3)
	if p==4:s+=path("M1 0L10 -4L18 0L10 4Z",GLASS,"#ffe7a4",.9)
	if p==0:s+=path("M-8 -3H3L10 0L3 3H-8Z",CERAMIC)
	if p==1:s+=pair(path("M-14 3L-9 10L1 4Z",ENAMEL))
	if p==2:s+=pair(path("M-12 4L-6 9L6 6L-1 3Z",BRASS))
	if p==3:s+=tube(-9,-5,6.7,ENAMEL)
	if p==4:s+=pair(at(0,7,tube(-15,-3,2.7,CERAMIC)))
	return scale_xy(.90+t*.06,.84+t*.096,s)


func tank(t:int,p:int) -> Array:
	# La silhouette du circuit de carburant change avec le niveau. Pour chaque
	# cuve, centre X, demi-largeur et demi-hauteur. Toutes partagent le même
	# plan de liquide, y compris les cuves secondaires plus courtes.
	var circuits := [
		[[0,8,13]], [[0,11,13]], [[-7,5,13],[7,5,13]],
		[[-11,4,9],[0,5,13],[11,4,9]], [[-12,3,11],[0,7,13],[12,3,11]],
		[[0,14,13]], [[-8,6,13],[8,6,13]], [[-13,4,13],[0,6,10],[13,4,13]],
		[[-13,3,8],[0,8,13],[13,3,8]], [[-12,5,10],[0,5,13],[12,5,10]],
		[[-9,7,13],[9,7,13]], [[-14,4,10],[0,7,13],[14,4,10]],
		[[-8,3,13],[0,3,10],[8,3,13],[-16,3,9],[16,3,9]],
		[[-11,6,13],[0,3,9],[11,6,13]], [[0,16,13]],
		[[-14,4,13],[0,8,11],[14,4,13]], [[-15,3,9],[-5,5,13],[5,5,13],[15,3,9]],
		[[-10,8,13],[10,8,13]], [[-15,4,10],[0,9,13],[15,4,10]],
		[[-13,6,13],[0,5,10],[13,6,13]]]
	var tanks:Array=circuits[t*5+p]
	var case_metal: String=[PIPE,CERAMIC,CHROME,BRASS][t]
	var circuit := path("M-12 -14H12L18 -8V9L12 15H-12L-18 9V-8Z",BLACK)
	var hose := ["M-4 -14H-13Q-18 -14 -18 -9V7Q-18 14 -11 14H-6",
		"M-7 -16H-15L-20 -10V12L-14 16H-3","M-2 -16H-14L-20 -6V7L-12 15H-3",
		"M-4 -17H-14L-21 -10V11L-13 17H-5"]
	circuit+=twin(line(hose[t],EDGE,5.9)+line(hose[t],"#96aabe",3.3)+line(hose[t],"#4b5360",1.3))
	var liquid:=""
	var front:=""
	for part in tanks:
		var x:int=part[0]
		var w:int=part[1]
		var h:int=part[2]
		var b:=mini(w-1,4+t)
		var shape:="M-%d -%dH%dL%d -%dV%dL%d %dH-%dL-%d %dV-%dZ"%[w-b,h,w-b,w,h-3,h-3,w-b,h,w-b,w,h-3,h-3]
		if p%2==0:
			shape="M-%d -%dQ-%d -%d 0 -%dQ%d -%d %d -%dV%dQ%d %d 0 %dQ-%d %d -%d %dZ"%[w,h-5,w,h, h,w,h,w,h-5,h-5,w,h,h,w,h,w,h-5]
		circuit+=at(x,0,path(shape,"#152534",CHROME,3.8))
		var gas:=path(shape,FUEL,"none")
		for i in range(1+int(w*.4)):
			gas+=disc(sin(i*1.83+x)*w*.51,cos(i*2.35+x)*h*.59,.7+.33*(i%3),"#fff0a0","#ffbc35",.32)
		liquid+=at(x,0,gas)
		var shell := '<g opacity=".14">'+path(shape,"#c1f3ff","none")+'</g>'
		shell+=path(shape,"none",BLACK,1.12)
		# Reflet fixe du verre au-dessus du carburant. Il reste visible à vide.
		shell+='<g opacity=".27">'+line("M%s -%sL%s -%s"%[-w*.69,h*.27,w*.42,h*.68],WHITE,1.7)+'</g>'
		shell+=line("M%s -%sV%s"%[-w*.60,h*.59,h*.62],"#fff4bf",1.05)
		if w>=7:
			shell+=line("M%s -%sV%s"%[w-2,h-4,h-4],"#812d18",1.52)
			for i in range(4):shell+=line("M%d %sh-3"%[w-1,i*4-6],"#ffec8c",1.15)
		var cap:=path("M-%d 0L-%d 4H%dL%d 0V-1H-%dZ"%[w+1,w-1,w-1,w+1,w+1],case_metal,EDGE,.94)
		cap+=line("M-%s 1h%s"%[w*.51,w*1.02],LIGHT,1.1)
		shell+=pair(at(0,h,cap))
		if p==1 or (t>=2 and p==4):shell+=tube(-w-1,w+1,1.9,case_metal)
		if p==3:shell+=pair(at(0,h*.53,tube(-w,w,1.3,PIPE)))
		front+=at(x,0,shell)
	var dock:=["M-9 -16H9L6 -20H-6Z","M-15 -13H15L9 -19H-9Z",
		"M-16 -14H16L11 -19H-11Z","M-18 -14H18L10 -20H-10Z",
		"M-17 -14H17L13 -20H-13Z"]
	front+=pair(path(dock[p],case_metal,EDGE,1.05))
	front+=path("M-6 -15L-4 -21H4L6 -15Z",COPPER,EDGE,.8)
	front+=line("M-2 -18H2",BLACK,2.1)
	if t>0:front+=twin(at(8,16,disc(0,0,2.9,PIPE)+disc(0,0,1.35,"#fff173",BLACK,.62)))
	if t==3:front+=path("M-5 14L0 10L5 14L3 20H-3Z",GLASS,"#532515")
	return [circuit,liquid,front]


func cockpit(k:int,t:int,p:int) -> String:
	# Le profil de cabine et les propulseurs dépendent du modèle. La verrière,
	# les ailes et leur flèche changent à chaque évolution.
	var canopy:=["M-9 5L-9 -6L0 -16L9 -6V5L0 12Z",
		"M-10 5Q-10 -12 0 -17Q10 -12 10 5L5 12H-5Z",
		"M-13 1L-10 -11L0 -16L10 -11L13 1L5 9H-5Z",
		"M-12 3L-6 -14L0 -18L6 -14L12 3L7 12L0 8L-7 12Z",
		"M-13 -2L-7 -12L0 -19L7 -12L13 -2L9 10L0 14L-9 10Z"]
	var wing:=["M6 4L11 -8L16 -9L19 6L14 12L6 10Z",
		"M7 1L10 -14L15 -2L20 13L11 9Z",
		"M8 -6L16 -13L20 -6V8L15 14L6 7Z",
		"M4 -9L15 -16L15 -5L22 7L20 14L7 9Z",
		"M6 -10L13 -17L20 -12L17 -2L22 6L18 17L9 8Z"]
	var hull:= ["M5 -4L13 -3L19 7L16 15L5 9Z","M6 -11L11 -18L19 15L9 10Z",
		"M8 -9L16 -12L21 -6V8L15 16L7 9Z","M8 3L16 -17L17 -1L22 13L10 10Z"]
	var fin:=path(hull[k],PIPE)+path(wing[p],ENAMEL)
	var engine:=["M8 5L14 3L16 14L12 17L7 14Z","M5 5L10 2L17 14L15 17L9 16Z",
		"M7 5L15 5L18 13L14 18H6Z","M7 2L17 5L13 17L8 16Z"]
	fin+=path(engine[k],CHROME)+line("M10 14h4","@c",2.4)
	if t==1:fin+=path("M6 -5L14 -19L17 -12L14 2Z",CERAMIC)
	if t==2:fin+=path("M8 -4L12 -21L20 -13L19 6L13 10Z",CERAMIC)+line("M14 -12L16 4","@m",2.2)
	if t==3:fin+=path("M8 -5L15 -22L20 -14L17 -6L23 10L14 17L13 2Z",BRASS)+gem(17,7,3)
	# La voilure repliée, la flèche et les nacelles sont spécifiques à chaque cockpit.
	var fin_sizes: Array = [[.79,.88],[.94,.76],[1.0,1.08],[.92,1.09],[1.0,1.0]]
	var spread:float = [.70,.87,1.04,.91,1.0][p]
	var flight := scale_xy(fin_sizes[p][0],fin_sizes[p][1],fin)
	if p==1:
		flight+=path("M7 1L12 -7L22 -17L19 6L14 12Z",ENAMEL)+line("M14 3L19 -10",WHITE,1.6)
	if p==2:
		flight+=path("M7 8L22 1V12L12 17Z",CHROME)+line("M12 12L19 7","@c",2)
	if p==3:
		flight+=path("M4 -7L7 -17L16 -22L14 -10L10 -5Z",ENAMEL)
	if p==4:
		flight+=path("M7 -10L16 -19L22 -12L16 2L10 6Z",ENAMEL)+gem(16,-9,3.8)
	var s:=disc(0,0,18,BLACK)+twin(scale_xy(.84+t*.058,.87+t*.052,flight))
	var glass:=path(canopy[p],CHROME,EDGE,1.5)+scale_xy(.8,.82,path(canopy[p],GLASS,"@d",1.3))
	glass+=path("M-6 -3L0 -11L4 -6L-5 1Z","#dfffff","none")
	if k==0:glass+=path("M-8 3L0 7L8 3L0 12Z",ENAMEL)
	if k==1:glass+=path("M-6 10L0 -4L6 10L0 6Z",ENAMEL)
	if k==2:glass+=line("M0 -12V10",INK,2.6)+twin(line("M1 0L8 -3",BLACK,1.6))
	if k==3:glass+=path("M-10 0L0 6L10 0L0 13Z",PIPE)+disc(0,6,2.5,GLASS)
	if t>=2:glass+=twin(path("M9 -5L12 1L6 11L4 6Z",ENAMEL))
	var w:float=[.88,.75,1.05,.89][k]
	if p==1:glass+=twin(path("M0 -12L10 -3L8 3L0 -4Z",ENAMEL))
	if p==2:glass+=line("M-10 3L0 1L10 3",BLACK,2.4)
	if p==3:glass+=path("M-9 -4L0 -18L9 -4L0 -10Z",CERAMIC)
	if p==4:glass+=twin(path("M2 0L10 4L6 12L2 8Z",CHROME))
	return s+scale_xy(w*spread+.04*t,.88+.06*t,glass)


func shield(k:int,t:int,p:int) -> String:
	var face:=["M0 -18L16 -9V7L0 18L-16 7V-9Z","M-16 -11L0 -18L16 -11L13 12L0 18L-13 12Z",
		"M-18 -7L-8 -17H8L18 -7V8L8 17H-8L-18 8Z","M0 -20L19 0L0 20L-19 0Z",
		"M-19 -9L0 -18L19 -9L14 12L0 20L-14 12Z"]
	var s:=path(face[p],PIPE,EDGE,1.4)+scale_xy(.82,.82,path(face[p],"@d","@c",1.45))
	if k==40:s=disc(0,0,18,CHROME)+disc(0,0,15,"@d","@c",1.3)
	var teeth:=["M-4 -17L0 -22L4 -17L2 -12H-2Z","M-8 -10L-6 -19L3 -21L6 -15L1 -10Z",
		"M-7 -12L-3 -22L0 -18L4 -22L7 -11Z","M-9 -14L-4 -20L8 -16L3 -11L-5 -9Z",
		"M-7 -13L-5 -19L0 -23L6 -18L7 -12L0 -9Z"]
	var tooth:=path(teeth[p],ENAMEL if k==20 else CERAMIC)+line("M-2 -16L2 -16",LIGHT if k==20 else "@m",2.2)
	if t==3:tooth+=disc(0,-16,3,GLASS)
	s+=radial(tooth,3+t if k==20 else 4+t,0 if p%2 else 45)
	return s+disc(0,0,10,BLACK)


func rotor(k:int,t:int,p:int) -> String:
	var blade:=["M-5 -6L-2 -11L5 -12L3 -8Z","M-3 -6L-5 -13L2 -11L5 -7Z",
		"M-4 -7Q-2 -16 7 -10L2 -8Z","M-4 -7L0 -14L5 -7L1 -5Z","M-5 -9L-4 -13L6 -12L8 -8L0 -6Z"]
	var s:=radial(path(blade[p],CHROME if k==40 else ENAMEL,EDGE,.9),3+t)
	var lens:=["M0 -6L6 0L0 6L-6 0Z","M-6 -5H6L4 5L0 7L-4 5Z",
		"M-8 0L-4 -6H4L8 0L4 6H-4Z","M-7 -2L0 -8L7 -2L4 7H-4Z","M-8 -3L-3 -8H3L8 -3V3L3 8H-3L-8 3Z"]
	s+=path(lens[p],GLASS,"@c",1.5)
	if k==20:s+=line("M-4 0L0 4L4 0",WHITE,1.4)
	if k==40:s+=disc(0,0,2.8,WHITE,"none")
	if k==25:s+=line("M-3 -2V2Q0 6 3 2V-2",BLACK,1.8)
	return s


func magnet(t:int,p:int) -> String:
	var prong:=["M1 18Q19 19 19 1V-13H10V0Q10 10 1 11Z",
		"M2 18L19 8V-14L12 -12L8 3L2 8Z","M0 19L16 12L22 -8L13 -15L10 -7L12 3L2 10Z",
		"M2 19Q24 14 19 -6L13 -16L9 -9L12 0L4 10Z","M1 20L17 14L22 1L18 -14L10 -11L9 6L0 10Z"]
	var metal: String=[CHROME,ENAMEL,CERAMIC,BRASS][t]
	var half:=path(prong[p],BRASS if t<3 else CHROME,EDGE,1.4)
	half+=path("M9 -9L11 -19L17 -21L22 -15L20 -7Z",metal)+line("M13 -14L18 -15",WHITE,2)
	if t>0:half+=path("M9 5L19 2L20 11L11 16L6 13Z",metal)
	if t>1:half+=path("M0 -18L8 -14L4 -9L0 -10Z",ENAMEL)
	if t==3:half+=gem(15,6,3.9)
	return twin(half)+disc(0,0,10,INK)


func drone(lv:int,open:bool) -> String:
	var s:=disc(-3,0,10,STEEL)+jewel(4.5)
	if lv==1:
		var arm:=path("M-6 6L2 15H14L20 5L12 9H6L4 4Z",COLOR)+disc(4,10,2.5,PIPE)
		return s+pair(group("rotate(19)" if open else "rotate(-9)",arm))
	var wing:=path("M-11 5L-15 11L-9 13L7 9L12 4L3 3Z","@t")+line("M-10 10L0 7","@c",2)
	if lv==3: wing+=path("M-4 6L13 5L17 9L1 11Z",COLOR)
	s+=pair(wing)+path("M-4 -6L13 0L-4 6Z",HOT)
	return group("scale(.65)" if lv==3 else "scale(.91)",s)


func ability(k:int,p:int) -> String:
	var s := disc(0,0,17,PIPE)+disc(0,0,14,INK,"@c",1.8)
	if p==1:s=path("M0 -19L19 0L0 19L-19 0Z",PIPE)+disc(0,0,13,BLACK,"@c",1.3)
	if p==2:s=disc(0,0,19,ENAMEL)+disc(0,0,15,BLACK,"@t",1.6)
	if k==55:
		s+=radial(path("M-3 -4L-6 -9Q0 -13 6 -9L3 -4Z",COLOR,"@c",.7),3,60+60*p)
		s+=jewel(2.4+p*.95)
	elif k==56:
		s+=path("M-4 -11H4V-4H11V4H4V11H-4V4H-11V-4H-4Z",COLOR)
		s+=line("M-11 0H-5L-2 -4L1 5L4 -1H10",WHITE,1.7)
	else:
		var delta:=path("M0 -12L10 9L0 5L-10 9Z",ENAMEL,"@c",.7)+line("M0 -5V5",WHITE,1.7)
		s+=delta if p==0 else twin(at(5.5,2,scale_xy(.52,.67,delta)))
		if p==2:s+=at(0,-6,scale_xy(.5,.62,delta))
	var wings := path("M13 -10L18 -8L21 1L18 8L13 10L15 0Z",STEEL)
	if p>=1: wings+=path("M10 -12L17 -16L21 -10L16 0Z",COLOR)
	if p>=2: wings+=path("M12 9L21 1L22 11L14 17Z",COLOR)+disc(17,10,3,HOT)
	if p>=1: wings+=path("M2 -12L7 -19L14 -15L8 -10Z","@t")
	if p>=2: wings+=path("M3 11L13 7L16 13L9 18Z",COLOR)+line("M7 14L12 12",WHITE,1.8)
	return s+twin(wings)


func spark(k:int, index:int) -> String:
	# La queue et le noyau sont une seule texture. Un seul rectangle par balle.
	var body := ""
	if k in [20,40]:
		var segment := path("M-4 -22L0 -23L4 -22L3 -21L0 -21L-3 -21Z","@c","none")
		var n := 16 if k==20 else 12
		if k==40:
			segment+=line("M-5 -22L-2 -18H2L5 -22","@c",.7)
		return disc(0,0,22,"none","@c",.45)+radial(segment,n)
	if index==5:
		return path("M-19 0L-5 -4L-1 -11L3 -4L22 0L4 3L0 11L-3 3Z",HOT,"@c",.8)+path("M-13 0L0 -3L14 0L0 3Z",WHITE,"none")
	if k==30:
		return path("M-22 0L-6 -3L3 -7L22 -5V5L5 7L-6 3Z",COLOR,"none")+path("M-11 0L21 -4V4Z",WHITE,"none")
	body+='<g opacity=".33">'+path("M-24 0L-2 -6L10 0L-2 6Z",HOT,"none")+'</g>'
	match k:
		10:
			body+=path("M-21 0L0 -3L6 0L0 3Z",COLOR,"@c",.6)+line("M-9 0H4",WHITE,2)
		15:
			body=path("M-25 0L-18 -4H19L25 0L19 4H-18Z",HOT,"@c",.9)+line("M-22 0H22",WHITE,2.2)
		35:
			body+=path("M-12 -7L8 0L-12 7L-4 0Z",COLOR,"@c")+path("M-14 0L-3 -2L6 0L-3 2Z",WHITE,"none")
		36:
			body+=disc(0,0,6,HOT,"@c")+disc(0,0,2.8,WHITE,"none")+line("M-12 -5L-4 -8L4 -7","@c",1)
		50:
			body+=path("M-12 0L-3 -6L8 0L-3 6Z",HOT,"@c",.9)+line("M-19 0H3",WHITE,1.4)
		61:
			body+=disc(0,0,4,HOT,GOLD)+line("M-7 0H2",WHITE,2)
	return body
