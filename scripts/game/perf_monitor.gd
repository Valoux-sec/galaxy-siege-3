extends RefCounted
## Monitoring de performance pour le développement (touche F3).
##
## L'overlay n'apparaît que dans une version de développement (`OS.is_debug_build`)
## et seulement sur demande explicite : la version distribuée ne l'affiche
## jamais. Les mesures sont lues depuis les compteurs réels du moteur et du
## contrôleur de jeu ; aucun chiffre n'est simulé.

static func lines(metrics: Dictionary) -> PackedStringArray:
	var fps := float(metrics.get("fps", 0.0))
	var frame_ms := float(metrics.get("frameMs", 0.0))
	var cpu_ms := float(metrics.get("cpuMs", -1.0))
	var gpu_ms := float(metrics.get("gpuMs", -1.0))
	var memory_mb := float(metrics.get("memoryMb", 0.0))
	var out := PackedStringArray()
	out.append("PERF  FPS %d  FRAME %.2f ms" % [int(round(fps)), frame_ms])
	out.append("CPU %.2f ms  GPU %s" % [maxf(cpu_ms, 0.0),
		("%.2f ms" % gpu_ms) if gpu_ms >= 0.0 else "n/a"])
	out.append("MEM %.1f MB  FX %d" % [memory_mb,
		int(metrics.get("particles", 0))])
	out.append("ENEMIES %d  PROJECTILES %d" % [int(metrics.get("enemies", 0)),
		int(metrics.get("projectiles", 0))])
	return out


static func should_show(debug_build: bool, enabled: bool) -> bool:
	## Verrou de distribution : jamais d'overlay dans une version normale.
	return debug_build and enabled


static func collect(controller_ref, fps: float, gpu_ms: float = -1.0,
		measured_frame_ms: float = -1.0) -> Dictionary:
	## Lit des compteurs peu coûteux, une seule fois par frame quand l'overlay
	## est visible. Les temps CPU proviennent des moniteurs du moteur.
	var enemies_active := 0
	var projectiles_active := 0
	var particles_active := 0
	if controller_ref != null:
		if controller_ref.enemies != null:
			enemies_active = (controller_ref.enemies.enemies as Array).size()
		if controller_ref.projectiles != null:
			projectiles_active = (controller_ref.projectiles.projectiles as Array).size()
			# Effets projetés (étincelles, impacts, explosions) encore actifs.
			particles_active = (controller_ref.projectiles.effects as Array).size()
	var frame_ms := measured_frame_ms if measured_frame_ms > 0.0 \
		else 1000.0 / maxf(fps, 1.0)
	var cpu_ms := (Performance.get_monitor(Performance.TIME_PROCESS) \
		+ Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	var memory_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	return {
		"fps": fps,
		"frameMs": frame_ms,
		"cpuMs": cpu_ms,
		"gpuMs": gpu_ms,
		"memoryMb": memory_mb,
		"enemies": enemies_active,
		"projectiles": projectiles_active,
		"particles": particles_active,
	}
