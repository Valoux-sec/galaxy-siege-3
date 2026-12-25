extends SceneTree
## Génère les 80 pièces HD et les 11 châssis, sans image intermédiaire.
## godot --headless --path . --script tools/build_module_plates.gd
## Le nez de la cabine est orienté vers +X, comme le pivot du canon en jeu.

const SERIES := ["cabin1", "cabin2", "cabin3", "gun50"]
const COLORS := ["#38e6ff", "#ffaa3e", "#c79aff", "#5ffad2"]
const GLASS := ["#0063ad", "#b9340b", "#5938cf", "#00776d"]
const CANOPIES := [
	"M-10 -12 L4 -11 L11 -6 L13 0 L11 6 L4 11 L-10 12 L-5 5 L-5 -5Z",
	"M-10 -9 L4 -13 L10 -10 L14 0 L10 10 L4 13 L-10 9 L-6 0Z",
	"M-7 -12 Q12 -13 14 0 Q12 13 -7 12 L-10 7 L-10 -7Z",
]


func _init() -> void:
	for i in range(SERIES.size()):
		for level in range(1, 21):
			var path := "res://assets/sprites/hd/%s_l%d/1.png" % [SERIES[i], level]
			var image := Image.new()
			if image.load_svg_from_string(_svg(i, level), 6.0) != OK \
					or image.get_used_rect().size.x < 216 \
					or DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK \
					or image.save_png(path) != OK:
				printerr("Erreur de génération ", path)
				quit(1)
				return
	var art := preload("res://scripts/hangar/module_art.gd")
	for level in range(11):
		var image := art.chassis(maxi(1, level), level == 0)
		var path := "res://assets/sprites/reborn_hull_%02d.png" % level
		if image == null or image.get_used_rect().size.x < 260 \
				or image.save_png(path) != OK:
			printerr("Châssis illisible ", level)
			quit(1)
			return
	print("80 modules HD et 11 châssis")
	quit()


func _svg(family: int, level: int) -> String:
	var accent: String = COLORS[family]
	var tier := floori((level - 1) / 5.0)
	var body := """<svg xmlns="http://www.w3.org/2000/svg" width="52" height="50" viewBox="-26 -25 52 50">
	<defs>
	<linearGradient id="alloy" x2="0.35" y2="1">
	<stop stop-color="#f4fcff"/><stop offset=".27" stop-color="#7794ac"/>
	<stop offset=".52" stop-color="#2b405b"/><stop offset=".77" stop-color="#657d97"/>
	<stop offset="1" stop-color="#172435"/></linearGradient>
	<linearGradient id="glass" x2=".28" y2="1">
	<stop stop-color="#faffff"/><stop offset=".22" stop-color="@light"/>
	<stop offset=".5" stop-color="@dark"/><stop offset=".72" stop-color="#051831"/>
	<stop offset="1" stop-color="@light"/></linearGradient>
	</defs>"""
	if family == 3:
		# Couronne seule, pour laisser visibles châssis et arme procédurale.
		body += """<circle r="19" fill="#09152b" stroke="#131d29" stroke-width="4"/>
		<circle r="18" fill="none" stroke="url(#alloy)" stroke-width="4"/>
		<circle r="14" fill="none" stroke="@light" stroke-width="1"/>"""
		for i in range(8):
			body += '<g transform="rotate(%d)">' % (i * 45)
			body += '<path d="M-5 -21H5L3 -15H-3Z" fill="#142438" stroke="#64829e" stroke-width=".6"/>'
			body += '<path d="M-2 -18H2" stroke="@light" stroke-width="1.6"/></g>'
	else:
		body += """<path d="M-21 -12L-14 -19H8L19 -11L24 -4V4L19 11L8 19H-14L-21 12Z"
		fill="url(#alloy)" stroke="#071022" stroke-width="2"/>
		<path d="M-18 -9H6L18 -4V4L6 9H-18Z" fill="#101d2e" stroke="#8baac5"/>
		<path d="M-16 -6H4L18 0L4 6H-16Z" fill="@dark"/>"""
		for side in [-1, 1]:
			body += '<g transform="scale(1 %d)">' % side
			body += """<path d="M-21 11H7L16 15L10 22H-10L-21 18Z" fill="#0c1b2e" stroke="#030c1d" stroke-width="1.6"/>
			<path d="M-16 13H6L13 16L9 20H-10L-16 17Z" fill="url(#alloy)" stroke="#859ab3" stroke-width=".5"/>
			<path d="M-21 12H-17V18H-21Z" fill="url(#glass)"/>
			<path d="M-20 7L-9 5V11L-15 12H-20Z" fill="#233858" stroke="#89a2b3" stroke-width=".6"/>
			<path d="M-19 8H-16V11H-19Z" fill="@light"/>
			<path d="M10 11L17 4L21 5L17 11L14 12Z" fill="@light"/>
			<path d="M-11 13L-7 19H-3L-7 13Z" fill="@dark"/>"""
			for i in range(tier + 1):
				body += '<path d="M%d 15l-1 3" stroke="@light" stroke-width="1.4"/>' % (8 - i * 2)
			body += "</g>"
		body += '<path d="%s" stroke="#091222" stroke-width="4"/>' % CANOPIES[family]
		body += '<path d="%s" fill="url(#glass)" stroke="#c7ebff" stroke-width=".75"/>' % CANOPIES[family]
		body += '<path d="M-3 -8L4 -7L9 -4L2 -5Z" fill="#f3ffff"/>'
		if family == 2:
			body += '<path d="M-8 0H14" stroke="#253958" stroke-width="1.5"/>'
		if family == 1:
			body += '<path d="M-3 -9L-1 0L-3 9" stroke="#101c29" stroke-width="2"/>'
	# Marquage du palier et des cinq niveaux au dos.
	body += '<rect x="-19" y="-6" width="5" height="12" rx="1" fill="#071729"/>'
	for i in range(5):
		var color := accent if i <= (level - 1) % 5 else "#3f5166"
		body += '<rect x="-18" y="%d" width="3" height="1" fill="%s"/>' % [i * 2 - 4, color]
	if family == 3:
		for i in range(tier + 1):
			body += '<path d="M16 %d h4" stroke="@light" stroke-width="1.3"/>' % (i * 2 - 3)
	return body.replace("@light", accent).replace("@dark", GLASS[family]) + "</svg>"
