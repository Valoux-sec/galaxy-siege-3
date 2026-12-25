extends RefCounted
## Pièces vectorielles propres au vaisseau. Une texture par variante, construite
## au premier affichage seulement. Repère des armes vers la droite, repère des
## instruments vers le haut. HangarAssets conserve les pivots de la simulation.

const COLORS := {
	0: "54eaff", 1: "58efff", 2: "ffb447", 3: "cb95ff",
	5: "ffae38", 10: "ff5968", 15: "ff7742", 20: "49ebff",
	25: "ffe193", 30: "ff8947", 35: "ff476a", 36: "62ff8b",
	40: "8cff65", 50: "4afaca", 55: "ff6354", 56: "57ffc3",
	57: "82beff", 60: "63d8ff", 61: "ffb43c", 62: "d684ff",
}
const SVG := """<svg xmlns="http://www.w3.org/2000/svg" width="@n" height="@n" viewBox="-@h -@h @n @n">
<defs>
<linearGradient id="steel" x1="0" x2="0.22" y2="1">
 <stop stop-color="#f6feff"/><stop offset=".18" stop-color="#a1bbcf"/>
 <stop offset=".47" stop-color="#4f6c88"/><stop offset=".65" stop-color="#283d59"/>
 <stop offset=".84" stop-color="#516783"/><stop offset="1" stop-color="#152337"/>
</linearGradient>
<linearGradient id="pipe" x2="0" y2="1">
 <stop stop-color="#24354c"/><stop offset=".12" stop-color="#90a5bb"/>
 <stop offset=".24" stop-color="#f9feff"/><stop offset=".4" stop-color="#9badbe"/>
 <stop offset=".59" stop-color="#465875"/><stop offset=".79" stop-color="#1b2b44"/>
 <stop offset="1" stop-color="#5a7a95"/>
</linearGradient>
<linearGradient id="armor" x2=".28" y2="1">
 <stop stop-color="white"/><stop offset=".1" stop-color="@c"/>
 <stop offset=".49" stop-color="@m"/><stop offset=".6" stop-color="@d"/>
 <stop offset="1" stop-color="@m"/>
</linearGradient>
<radialGradient id="light">
 <stop stop-color="white"/><stop offset=".27" stop-color="@c"/>
 <stop offset=".58" stop-color="@m"/><stop offset=".85" stop-color="@d"/>
 <stop offset="1" stop-color="#041122"/>
</radialGradient>
<radialGradient id="halo">
 <stop stop-color="@c" stop-opacity=".85"/><stop offset="1" stop-color="@c" stop-opacity="0"/>
</radialGradient>
</defs>"""
static var _cache: Dictionary = {}


static func _raster(body: String, kind: int, n: int, resolution: float) -> Image:
	var color := Color(str(COLORS.get(kind, "54eaff")))
	var svg := SVG.replace("@n", str(n)).replace("@h", str(n / 2)) + body + "</svg>"
	svg = svg.replace("@c", "#" + color.to_html(false)) \
		.replace("@m", "#" + color.darkened(0.35).to_html(false)) \
		.replace("@d", "#" + color.darkened(0.77).to_html(false))
	var image := Image.new()
	if image.load_svg_from_string(svg, resolution) != OK:
		push_error("Pièce vectorielle illisible pour le module %d" % kind)
		return null
	return image


static func _bake(key: String, body: String, kind: int, n: int = 50,
		resolution: float = 3.0, logical: bool = true) -> Texture2D:
	var image := _raster(body, kind, n, resolution)
	if image == null:
		return null
	image.fix_alpha_edges()
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	if logical:
		texture.set_meta("logical_size", Vector2.ONE * n)
	_cache[key] = texture
	return texture


static func chassis(level: int, alien: bool) -> Image:
	# La coque est pré-calculée par tools/build_module_plates.gd. Les coins
	# sont échancrés pour conserver la silhouette de chaque case assemblée.
	var tier := mini((level - 1) / 3, 3)
	var color: int = [0, 60, 61, 62][tier]
	var body := """<path d="M-25 -15L-16 -24H16L25 -15V15L16 24H-16L-25 15Z"
	 fill="#06101f" stroke="#01060d" stroke-width="1.5"/>
	<path d="M-23 -13L-14 -22H14L23 -13V13L14 22H-14L-23 13Z"
	 fill="url(#steel)" stroke="#97bad0" stroke-width=".7"/>
	<path d="M-21 -12L-11 -20H11L21 -12V12L11 20H-11L-21 12Z"
	 fill="#0c1a31" stroke="#152336" stroke-width="1.6"/>
	<circle r="18" stroke="#7f9db6" stroke-width=".65" fill="#192b3e"/>
	<circle r="15" stroke="#050e1d" stroke-width="2.5" fill="#0d192b"/>"""
	if alien:
		color = 35
		body = body.replace("#192b3e", "#402338").replace("#0c1a31", "#290f22")
	for quadrant in range(4):
		body += '<g transform="rotate(%d)">' % (quadrant * 90)
		body += """<path d="M-7 -24H7L10 -20H-10Z" fill="#0c1a2a" stroke="#294257"/>
		<path d="M-6 -23H6L4 -21H-4Z" fill="#57748b"/>
		<path d="M9 -23H17L24 -16V-9L20 -8L9 -18Z" fill="url(#steel)" stroke="#061021"/>
		<path d="M12 -22H16L21 -17L18 -17Z" fill="white" opacity=".8"/>
		<circle cx="17" cy="-16" r="2" fill="#1b293f"/>
		<circle cx="17" cy="-16" r="1" fill="#829eb4"/>
		<path d="M21 -11L12 -20" stroke="#071426" stroke-width="1.4"/>"""
		for i in range(3):
			body += '<path d="M%d -17l1 -2" stroke="#597992" stroke-width=".65"/>' % (i * 3 - 3)
		if tier > 0 or alien:
			body += '<path d="M11 -21L13 -22L22 -13L21 -11Z" fill="url(#armor)"/>'
		if tier >= 2 or alien:
			body += '<path d="M-20 -9L-17 -13L-13 -9L-18 -5Z" fill="url(#armor)" stroke="#070f22"/>'
		if alien:
			body += '<path d="M-23 -8Q-21 -15 -10 -16L-16 -11L-17 -6Z" fill="url(#armor)"/>'
		body += "</g>"
	for j in range(level):
		body += '<path d="M-1 -22H1" stroke="@c" stroke-width="1.4" transform="rotate(%d)"/>' % (j * 36)
	return _raster(body, color, 52, 1024.0 / 52.0 if alien else 6.0)


static func trim(kind: int, level: int) -> Texture2D:
	var key := "trim:%d:%d" % [kind, level]
	if _cache.has(key):
		return _cache[key]
	var body := ""
	var tier := mini(3, (level - 1) / 5)
	if kind in [0, 1, 2, 3]:
		# Deux ailerons blindés. Le cockpit reste découvert.
		for side in [-1, 1]:
			body += '<g transform="scale(%d 1)">' % side
			body += """<path d="M17 -13L22 -8L24 12L19 19L16 10L18 3Z" fill="url(#steel)" stroke="#041022"/>
			<path d="M19 -8L21 -6L22 8L19 10Z" fill="#09172b"/>
			<path d="M20 -5V5" stroke="@c" stroke-width="1.2"/>
			<path d="M14 13L20 14L18 20L13 19Z" fill="url(#armor)" stroke="#041022"/>"""
			if tier > 0:
				body += '<path d="M12 -18L17 -16L19 -8L16 -7L13 -12Z" fill="url(#armor)" stroke="#061527"/>'
			if tier > 1:
				body += '<path d="M16 -18L17 -23L21 -8L17 -12Z" fill="url(#steel)" stroke="#060c16"/>'
			body += "</g>"
		if kind == 0:
			body += """<path d="M-8 -10L0 -16L8 -10L6 0L0 4L-6 0Z" fill="url(#light)" stroke="#091830" stroke-width="1.2"/>
			<path d="M-6 -9L0 -14L5 -11L-4 -5Z" fill="white" opacity=".65"/>
			<path d="M-7 -10L0 -15L7 -10" fill="none" stroke="#cbf6ff" stroke-width=".8"/>"""
	elif kind in [20, 40]:
		for i in range(4):
			body += '<g transform="rotate(%d)">' % (45 + i * 90)
			body += """<path d="M-6 -22L-4 -24H4L6 -22L4 -20H-4Z" fill="url(#steel)" stroke="#061020"/>
			<path d="M-3 -22H3" stroke="@c" stroke-width="1.3"/></g>"""
	elif kind == 25:
		if level > 3:
			body += """<circle r="9" fill="#081727" stroke="url(#steel)" stroke-width="2.5"/>
			<circle r="7" fill="url(#light)"/><circle r="3" fill="#112239" stroke="#fff" stroke-width=".6"/>
			<path d="M-5 0L0 5L5 0L0 -5Z" fill="none" stroke="@c"/>"""
		for i in range(3):
			body += '<path transform="rotate(%d)" d="M-6 -17L0 -14L6 -17" stroke="@c" stroke-width="1.6" fill="none"/>' % (i * 120)
	else:
		for side in [-1, 1]:
			body += '<g transform="scale(%d 1)">' % side
			if kind == 5:
				body += """<path d="M14 -15H18L21 -11V13L18 16H14Z" fill="url(#steel)" stroke="#051226" stroke-width="1.3"/>
				<path d="M16 -11H19V12H16Z" fill="#422217"/>
				<path d="M17 -10V10" stroke="@c" stroke-width="1.4"/>
				<path d="M15 -7H20M15 4H20M15 9H20" stroke="#162636" stroke-width="1.5"/>"""
			else:
				body += """<path d="M13 -14L18 -17L22 -10V10L16 17L13 11L16 6V-7Z" fill="url(#steel)" stroke="#091224" stroke-width="1.15"/>
				<path d="M17 -11L20 -8V7L17 11Z" fill="#0b172e"/>
				<path d="M18 -7V6" stroke="@c" stroke-width="1.4"/>
				<path d="M17 -3H21M17 3H21" stroke="#1b3046" stroke-width="1.4"/>
				<path d="M13 -14L18 -16L20 -11L16 -9Z" fill="url(#armor)" stroke="#020916" stroke-width=".6"/>"""
				if kind == 30:
					body += '<path d="M9 -15H14L16 -9V9L13 14H9Z" fill="url(#steel)" stroke="#061328"/><path d="M11 -12V10" stroke="@c" stroke-width="1.4"/><path d="M10 -6H15M10 6H15" stroke="#142331" stroke-width="1.4"/>'
				if kind in [60, 61, 62]:
					body += '<path d="M16 9L20 12L14 17L12 14Z" stroke="#031327" fill="url(#armor)"/>'
			if tier >= 2:
				body += '<path d="M21 -7H23V7H21Z" stroke="#0a1121" fill="url(#armor)"/>'
			body += "</g>"
	# Connecteur arrière à cinq segments. Le nombre de diodes indique le
	# niveau dans le palier, les barrettes latérales matérialisent le palier.
	body += """<path d="M-13 18H13L9 24H-9Z" fill="#041022" stroke="#657994" stroke-width=".65"/>
	<path d="M-11 19H11" stroke="#2f526e" stroke-width=".8"/>"""
	for dot in range(5):
		body += '<path d="M%d 21.5h2.5" stroke="%s" stroke-width="1.8"/>' % [
			dot * 3.4 - 8, "@c" if dot <= (level - 1) % 5 else "#28445a"]
	for side in [-1, 1]:
		for stripe in range(tier):
			body += '<path d="M%d %dl%d 2" stroke="@c" stroke-width=".95"/>' % [
				(12 + stripe * 2) * side, 14 - stripe, side * 2]
	if level > 20:
		for i in range(1 + (level - 21) / 5):
			body += '<path d="M-2 -21L0 -23L2 -21L0 -19Z" fill="#ffda7c" stroke="#522c11" stroke-width=".6" transform="rotate(%d)"/>' % (i * 90)
	return _bake(key, body, kind)


static func ability(kind: int, level: int) -> Texture2D:
	var key := "ability:%d:%d" % [kind, level]
	if _cache.has(key):
		return _cache[key]
	var body := """<path d="M-12 -19H12L19 -12V12L12 19H-12L-19 12V-12Z"
	  fill="url(#steel)" stroke="#040c1b"/>
	<path d="M-11 -17H11L17 -11V11L11 17H-11L-17 11V-11Z" fill="#0a1322" stroke="@c"/>
	<circle r="15" fill="url(#light)" opacity=".55"/>
	<circle r="13" fill="#020d1b" stroke="@c" stroke-width=".7"/>
	<circle r="11" fill="url(#halo)"/>"""
	match kind:
		55:
			for i in range(3):
				body += '<path d="M-5 -9Q0 -12 5 -9L2 -4H-2Z" fill="#ffeed9" transform="rotate(%d)"/>' % (i * 120)
			body += '<circle r="2.6" fill="#fff"/><circle r="1.5" fill="@c"/>'
		56:
			body += """<path d="M-3 -9H3V-3H9V3H3V9H-3V3H-9V-3H-3Z" fill="#efffff"/>
			<path d="M-8 0H-3L-1 -3L1 3L3 0H8" stroke="#118462" fill="none"/>"""
		57:
			body += """<path d="M0 -10L5 3L0 1L-5 3Z" fill="white"/>
			<path d="M-7 -2L-4 8L-11 5ZM7 -2L11 5L4 8Z" fill="#cef5ff"/>
			<path d="M0 4V10" stroke="@c" stroke-width="2"/>"""
	for i in range(level):
		body += '<path d="M%d -15h3" stroke="@c" stroke-width="1.6"/>' % (i * 5 - (level - 1) * 2.5 - 1)
	return _bake(key, body, kind, 42, 5.0)


static func field(kind: int, level: int) -> Texture2D:
	var key := "field:%d:%d" % [kind, level]
	if _cache.has(key):
		return _cache[key]
	var body := """<circle r="23" fill="url(#steel)" stroke="#051120" stroke-width="1.5"/>
	<circle r="20" fill="#102039" stroke="#081528" stroke-width="2"/>
	<circle r="18" fill="url(#light)" stroke="@c"/>
	<circle r="13" fill="none" stroke="white" stroke-width=".7" opacity=".65"/>"""
	var count := 6 if kind == 20 else 4
	for i in range(count):
		body += '<g transform="rotate(%d)">' % (i * 360 / count + (0 if kind == 20 else 45))
		body += """<path d="M-5 -21H5L3 -9L0 -6L-3 -9Z" fill="url(#steel)" stroke="#071625"/>
		<path d="M-3 -19H3L0 -10Z" fill="#101c29"/>
		<path d="M0 -17V-12" stroke="@c" stroke-width="1.6"/></g>"""
	if kind == 40:
		body += '<path d="M0 -12L12 0L0 12L-12 0Z" stroke="#fff" stroke-width=".6" fill="url(#armor)"/>'
	body += """<circle r="8" fill="#071328" stroke="url(#steel)" stroke-width="2"/>
	<circle r="6" fill="url(#light)" stroke="@c"/>
	<path d="M-4 -2Q-3 -5 1 -4L-2 -2Z" fill="#fff"/>"""
	for i in range(level - 10):
		body += '<path d="M-1 -21H1" stroke="@c" stroke-width="1.8" transform="rotate(%d)"/>' % (i * 36)
	return _bake(key, body, kind, 50, 5.0)


static func tank(level: int) -> Dictionary:
	# Les trois calques partagent les mêmes coordonnées physiques. Le moteur
	# découpe le liquide selon le carburant réel, sans étirer le verre.
	var key := "reservoir:%d" % level
	if _cache.has(key):
		return _cache[key]
	var art := """<path d="M-11 -14V14M11 -14V14" stroke="#09152b" stroke-width="5"/>
	<path d="M-11 -14V14M11 -14V14" stroke="url(#steel)" stroke-width="3"/>
	<path d="M-7 -11V11" stroke="#ffffdb" opacity=".75" stroke-width="1.2"/>
	<path d="M-5 -11V8" stroke="white" opacity=".16" stroke-width="2"/>"""
	for side in [-1, 1]:
		art += '<g transform="scale(1 %d)">' % side
		art += """<path d="M-10 12H10L14 15V18L8 22H-8L-14 18V15Z" fill="url(#steel)" stroke="#030c22" stroke-width="1.2"/>
		<path d="M-13 16H13" stroke="#15273e" stroke-width="2"/>
		<rect x="-5" y="13" width="10" height="6" fill="#0a1725" stroke="#759cb3"/>
		<path d="M-3 16H3" stroke="@c" stroke-width="2"/></g>"""
	for tick in range(5):
		art += '<path d="M9 %dh-4" stroke="#4a250d" stroke-width="1"/>' % (tick * 4 - 8)
	var glass := '<rect x="-10" y="-13" width="20" height="26" fill="%s"/>'
	var scale := Vector2.ONE / 6.0
	if not _cache.has("tank-back"):
		_bake("tank-back", glass % "#071428", 5, 50, 6, false)
		_bake("tank-liquid", glass % "url(#armor)", 5, 50, 6, false)
	var fuel := {"art": _bake(key + ":bezel", art, 5, 50, 6, false),
		"backdrop": _cache["tank-back"], "fill": _cache["tank-liquid"],
		"scale": scale, "mask_scale": scale, "top": 72, "bottom": 228}
	_cache[key] = fuel
	return fuel


static func gun(kind: int, level: int, mid: float, muzzle: float, seed: int) -> Texture2D:
	# La géométrie d'origine est calculée par le générateur du jeu. L'art
	# s'étend du pivot à la bouche mesurée pour CE module, sans déplacer le tir.
	var tier := mini((level - 1) / 5, 3)
	var variant := posmod(seed, 4) if kind == 50 else 0
	var key := "gun:%d:%d:%.3f:%.3f:%d" % [kind, level, mid, muzzle, variant]
	if _cache.has(key):
		return _cache[key]
	var body := '<g transform="translate(%f 0)">' % -mid
	body += """<circle r="14" fill="#030916" stroke="#68849e" stroke-width="1"/>
	<circle r="12" fill="url(#steel)" stroke="#0a1121" stroke-width="1.5"/>
	<circle r="10" fill="#0b1628" stroke="@c" stroke-width="1.4"/>"""
	# Le fût est dessiné sur 30 unités, puis ajusté à l'extrémité réelle.
	body += '<g transform="scale(%f 1)">' % (muzzle / 30.0)
	match kind:
		10:
			for side in [-1, 1]:
				body += '<g transform="scale(1 %d)">' % side
				body += """<path d="M4 3H28V8H4Z" fill="url(#pipe)" stroke="#020916" stroke-width=".9"/>
				<path d="M5 1H16L19 4V8L16 10H5Z" fill="url(#armor)" stroke="#101c2e"/>
				<path d="M24 2H30V9H24Z" fill="url(#pipe)" stroke="#071322"/>
				<path d="M26 2V9" stroke="#132238"/>
				<path d="M29 4V7" stroke="#fff9ce"/></g>"""
		15:
			body += """<path d="M3 -6H30V6H3Z" fill="url(#pipe)" stroke="#071324" stroke-width="1"/>
			<path d="M9 0H30" stroke="@c" stroke-width="3"/><path d="M9 0H30" stroke="#fff3cd" stroke-width="1"/>"""
			for r in range(3 + tier):
				body += '<g transform="translate(%f 0)">' % (12 + r * 14.0 / (3 + tier))
				body += """<path d="M0 -8V8" stroke="#081625" stroke-width="3.3"/>
				<path d="M0 -7V7" stroke="@c" stroke-width="1.7"/></g>"""
			body += '<path d="M29 -7V7" stroke="white" stroke-width="1.8"/>'
		35:
			body += """<path d="M0 -6L15 -8L29.5 0L15 8L0 6Z" fill="url(#armor)" stroke-linejoin="round" stroke="#110a20"/>
			<path d="M9 -3L30 0L9 3Z" fill="#fff5c3"/>
			<path d="M6 -10Q19 -17 29 -4L14 -7L10 -3H3ZM6 10Q19 17 29 4L14 7L10 3H3Z"
			 fill="url(#steel)" stroke-linejoin="round" stroke="#230e2b" stroke-width="1.2"/>"""
			for i in range(2 + tier):
				body += '<path d="M%d -9L%d -5V5L%d 9" fill="none" stroke="#540e25" stroke-width="1.8"/>' % [9+i*3,11+i*3,9+i*3]
		36:
			body += """<path d="M0 -10L19 -7L29 0L19 7L0 10Z" fill="#091828" stroke="url(#steel)" stroke-width="2"/>
			<ellipse cx="22" rx="8" ry="7" fill="url(#light)" stroke="@c"/>
			<ellipse cx="22" rx="4" ry="3" fill="white" opacity=".8"/>"""
			for side in [-1, 1]:
				body += '<g transform="scale(1 %d)">' % side
				body += """<path d="M3 5L17 9L29 6L23 12L8 13L0 10Z" fill="url(#armor)" stroke="#0a172b"/>
				<path d="M4 7L18 10L24 9" fill="none" stroke="#e0fff3" stroke-width="1.2"/></g>"""
		50:
			body += """<path d="M3 -8H26L30 -4V4L26 8H3Z" fill="url(#pipe)" stroke="#081324"/>
			<path d="M10 -4H29V4H10Z" fill="#081426"/><path d="M13 -1H29V1H13Z" fill="@c"/>"""
			for i in range(2 + variant):
				body += '<path d="M%d -8v4M%d 4v4" stroke="#172639" stroke-width="1.6"/>' % [12 + i * 3, 12 + i * 3]
			body += '<path d="M26 -7V7" stroke="#ffc56a" stroke-width="2.5"/>'
	body += "</g>"
	# Blindage articulé. Le noyau et les ailettes tournent avec le fût.
	if kind == 35:
		body += """<path d="M-14 0L-7 -13L5 -12L12 0L5 12L-7 13Z" fill="url(#armor)" stroke="#23102c" stroke-width="1.6"/>
		<path d="M-8 0L-4 -9L5 -6L8 0L5 6L-4 9Z" fill="url(#light)" stroke="#340e24"/>
		<path d="M-3 -7L2 0L-3 7Z" fill="#170c24"/>"""
	else:
		body += """<path d="M-13 -6L-7 -13H5L12 -7V7L5 13H-7L-13 6Z" fill="url(#armor)" stroke="#07101e" stroke-width="1.4"/>
		<path d="M-11 -5L-6 -10H3L9 -6V6L3 10H-6L-11 5Z" fill="url(#steel)" stroke="#0d1a2c"/>
		<circle cx="-1" r="7" fill="#081328" stroke="#233c4d"/>
		<circle cx="-1" r="5.3" fill="url(#light)" stroke="@c" stroke-width="1.1"/>"""
		if kind == 10:
			body += '<path d="M-4 -2H2M-4 2H2" stroke="#2b0e1e" stroke-width="2"/>'
		elif kind == 15:
			body += '<path d="M-6 0H5" stroke="white" stroke-width="1.5"/>'
		elif kind == 50:
			body += '<path d="M-6 0L-1 -5L4 0L-1 5Z" fill="none" stroke="#ffd889" stroke-width="1.6"/>'
	for side in [-1, 1]:
		body += '<g transform="scale(1 %d)">' % side
		if tier >= 2:
			body += '<path d="M-10 10L-7 14L10 15L14 10L4 11Z" fill="url(#pipe)" stroke="#091625"/>'
		for i in range(tier + 1):
			body += '<path d="M%d 10l1 3" stroke="@c" stroke-width="1.5"/>' % (i * 3 - 5)
		body += "</g>"
	body += "</g>"
	return _bake(key, body, kind, 64, 5.0)
