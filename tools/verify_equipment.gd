extends Node
## godot --headless res://tools/verify_equipment.tscn -- --verify-data
## Contrôle les planches montées, indépendamment des tests des visuels de secours.

var checks := 0
var failures := []
var shots := 0


func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)


func _ready() -> void:
	call_deferred("_verify")


func _verify() -> void:
	if not App.test_mode:
		get_tree().quit(2)
		return
	var cat := ModuleCatalog.new()
	var weapon := WeaponSystem.new()
	var system := ProjectileSystem.new()
	var target := CombatTarget.new()
	weapon.setup(ShipController.new(),system)
	target.configure("dummy",Vector2(350,100),12,10000000)
	weapon.register_target(target)
	var total := 0
	for type in cat.type_order:
		var id := int(type)
		var prev := PackedByteArray()
		var profiles := {}
		for lv in range(1,cat.max_level_for(id)+1):
			var name_tag := "%d / %d" % [id,lv]
			var recipe := {"R":lv,"G":1,"B":1} if id==50 else {}
			var m := cat.make_module(id,lv,"store",Vector2i(-1,-1),0,recipe)
			var layers := HangarAssets.mounted_layers(m,1)
			var brow := HangarAssets.EQUIPMENT.texture(id,lv)
			expect(brow!=null and layers.size()>=2 and layers[1].texture==brow,"planche "+name_tag)
			if brow == null:
				continue
			var stamp := PackedByteArray()
			for i in range(HangarAssets.EQUIPMENT.planes(id)):
				var tile := HangarAssets.EQUIPMENT.texture(id,lv,i)
				var img := tile.get_image()
				expect(img!=null and img.get_used_rect().has_area(),"calque %d "%i + name_tag)
				stamp.append_array(img.get_data())
				# Comparer la géométrie seule. Un changement de couleur, de socle
				# ou de badge ne suffit pas pour valider une arme.
				if i==(0 if id<4 else 1) or (i==2 and id==30):
					var alpha := img.duplicate() as Image
					alpha.convert(Image.FORMAT_RGBA8)
					var rgba := alpha.get_data()
					var shape := PackedByteArray()
					shape.resize(img.get_width()*img.get_height())
					for pixel in range(shape.size()):
						shape[pixel]=int(rgba[4*pixel+3]>127)
					var signature := "%d:%s"%[i,shape.hex_encode()]
					expect(not profiles.has(signature),"profil mécanique %d "%i+name_tag)
					profiles[signature]=true
			if not prev.is_empty():
				expect(prev!=stamp,"évolution "+name_tag)
			prev=stamp
			if id in GameShipModule.SHOOTER_TYPES:
				var part := GameShipModule.new()
				part.setup(m)
				part.gun.target=target
				part.position=Vector2(350,215)
				part.gun.angle=-PI*0.5
				system.setup(Vector2(820,480))
				if id!=30:
					var src := HangarAssets.source_gun_metrics(m)
					expect(absf(part.gun.shoot_point-float(src.shootPoint))<0.01,"portée "+name_tag)
					var layer: Dictionary = layers[2]
					var image := (layer.texture as Texture2D).get_image()
					var tip: float = (float(image.get_used_rect().end.x)/3.0-26.0)*layer.scale.x + layer.offset.x
					expect(absf(tip-part.gun.shoot_point)<1.0,"bouche "+name_tag)
				else:
					expect(layers[3].rocket and layers[3].texture==HangarAssets.EQUIPMENT.texture(30,lv,2),"missile "+name_tag)
				if part.uses_charged_laser():
					weapon.call("_start_charged_beam",part)
				else:
					weapon.call("_shoot",part)
				expect(not system.projectiles.is_empty(),"création du tir "+name_tag)
				for shot:GameProjectile in system.projectiles:
					shots+=1
					if id==30:
						expect(shot.velocity.normalized().dot(Vector2.UP)>.999,"départ missile "+name_tag)
					expect(shot.level==lv and shot.owner_type==id,"type et niveau du tir "+name_tag)
				if id!=30:
					expect(system.effects.any(func(e): return e.shot_family==id and e.shot_level==lv),"flash "+name_tag)
				part.release()
			total+=1
	system.clear()
	expect(total==365,"catalogue")
	for angle in [0.0,PI/6,PI/2,PI,PI*1.25,PI*1.5]:
		var launcher:=GameShipModule.new()
		launcher.setup(cat.make_module(30,8,"store",Vector2i(-1,-1),0,{}))
		var rocket:=GameProjectile.new()
		rocket.setup_rocket(Vector2.ZERO,angle,1,8,null,launcher,Vector2(820,480))
		expect(rocket.velocity.is_equal_approx(Vector2.RIGHT.rotated(angle)*rocket.speed),"axe "+str(angle))
		launcher.release()
	for index in range(25):
		var spark:=HangarAssets.EQUIPMENT.spark(index)
		expect(spark!=null and spark.get_image().get_used_rect().has_area(),"effet %d"%index)
	for i in range(4):
		var terrain := TerrainGenerator.new()
		terrain.tileset_index=i
		var art := GameView.terrain_atlas(terrain)
		expect(art!=null and art.get_meta("terrain_banks",0)==6,"terrains %d"%i)
		var image := art.get_image()
		for bank in range(6):
			for mask in range(16):
				var center := Vector2i((mask%8)*128+64,(bank*2+mask/8)*128+64)
				var valid := image.get_pixelv(center).a>0.95
				for corner in [Vector2i(1,1),Vector2i(-1,1),Vector2i(-1,-1),Vector2i(1,-1)]:
					if image.get_pixelv(center+corner*60).a>0.05:
						valid=false
				expect(valid,"raccord %d %d %d"%[i,bank,mask])
	print("EQUIPMENT_REPORT ",JSON.stringify({"checks":checks,"shots":shots,"variants":total,
		"failures":failures,"ok":failures.is_empty()}))
	get_tree().quit(0 if failures.is_empty() else 1)
