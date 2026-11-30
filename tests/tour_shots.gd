extends Node3D
## Screenshots of places: zone, position, yaw, pitch.   xvfb-run godot --path . res://tests/tour_shots.tscn -- outdir set
const SETS := {
	"memories": [["city", Vector3(0, 0.2, 24.0), 0.0, 6.0, "mem_city", "fountain_on"], ["remember", Vector3(0, 0.05, -106.0), 0.0, 4.0, "mem_remember"],
		["maze", Vector3(0, 0.05, 0), 45.0, 0.0, "mem_maze"], ["deep", Vector3(-48.5, 0.05, 28.0), 90.0, -4.0, "mem_deep"],
		["seabed", Vector3(0, 0.05, -40.0), 0.0, 4.0, "mem_seabed"], ["abyss", Vector3(0, 0.05, -72.5), 0.0, 2.0, "mem_abyss"],
		["compression", Vector3(0.5, 0.05, -17.0), 0.0, 0.0, "mem_compression"], ["tenement", Vector3(-1.8, 0.05, -9.0), 80.0, -6.0, "mem_tenement"],
		["above", Vector3(24, 0.05, -66.5), 0.0, 4.0, "mem_above"], ["blackout", Vector3(0, 0.05, -6.0), 0.0, 2.0, "mem_blackout"],
		["stilllife", Vector3(0, 0.05, -70.0), 0.0, 4.0, "mem_stilllife"], ["openspace", Vector3(0, 0.05, -150.0), 70.0, 4.0, "mem_openspace"],
		["pattern", Vector3(0, 0.05, -20.0), 0.0, 0.0, "mem_pattern"], ["quiet", Vector3(0, 0.05, -14.0), 0.0, 0.0, "mem_quiet"],
		["bedroom", Vector3(0.3, 0.05, 1.8), 0.0, -12.0, "mem_bedroom"], ["rest1", Vector3(0, 0.05, 2.0), 0.0, 0.0, "mem_rest"]],
	"mall": [["stilllife", Vector3(0, 0.05, -1.5), 0.0, -2.0, "mall_entrance"], ["stilllife", Vector3(-3.5, 0.05, -20.0), 70.0, -4.0, "mall_windows"],
		["stilllife", Vector3(-4.6, 0.05, -14.5), 90.0, -6.0, "mall_window_close"], ["stilllife", Vector3(-5.0, 0.05, -36.5), 90.0, -8.0, "mall_family"],
		["stilllife", Vector3(0, 0.05, -70.0), 0.0, 4.0, "mall_escalators"], ["stilllife", Vector3(0, 5.05, -96.5), 0.0, -3.0, "mall_gallery"]],
	"blackout": [["blackout", Vector3(0, 0.05, -6.0), 0.0, 2.0, "bo_street"], ["blackout", Vector3(4.0, 0.05, -30.0), -60.0, 6.0, "bo_houses"],
		["blackout", Vector3(-3.0, 0.05, -62.0), 160.0, 6.0, "bo_poles"], ["blackout", Vector3(29.5, 0.05, -50.0), 0.0, -4.0, "bo_gate"]],
	"openspace": [["openspace", Vector3(0, 0.05, -60.0), 0.0, 3.0, "os_road"], ["openspace", Vector3(0, 0.05, -150.0), 70.0, 4.0, "os_hills"],
		["openspace", Vector3(-30, 0.05, -20.0), 120.0, 2.0, "os_carpark"], ["openspace", Vector3(5, 0.05, -230.0), 0.0, 3.0, "os_station"]],
	"bench": [["city", Vector3(-9.0, 0.3, -0.6), 0.0, -12.0, "bench_city_front"], ["city", Vector3(-7.2, 0.3, 2.0), 90.0, -10.0, "bench_city_side"],
		["quiet", Vector3(14.0, 0.05, -39.8), 0.0, -12.0, "bench_quiet_front"], ["quiet", Vector3(15.8, 0.05, -42.5), 90.0, -10.0, "bench_quiet_side"]],
	"items": [["bedroom", Vector3(-1.2, 0.05, -0.6), 90.0, -22.0, "it_desk"], ["tenement", Vector3(0, 0.05, -6.0), 0.0, -4.0, "it_doors"],
		["abyss", Vector3(-5.0, 0.05, -23.6), 0.0, 6.0, "it_valves"], ["openspace", Vector3(17.0, 0.05, -270.6), 0.0, 4.0, "it_phone"],
		["city", Vector3(-9.0, 0.6, -1.2), 0.0, -30.0, "it_pigeons"]],
	"rooms": [["bedroom", Vector3(0.3, 0.05, 1.8), 0.0, -12.0, "rm_bedroom"], ["bedroom", Vector3(0.6, 0.05, 0.2), 90.0, -16.0, "rm_desk"],
		["bedroom", Vector3(-0.4, 0.05, 0.2), -90.0, -14.0, "rm_bed"], ["city", Vector3(0, 0.3, 7.0), 0.0, -6.0, "pk_fountain"],
		["city", Vector3(2.4, 0.3, -4.5), 0.0, -8.0, "pk_cart"], ["city", Vector3(66.0, 0.3, -31.5), -90.0, -2.0, "pk_shelter"]],
	"apt": [["tenement", Vector3(-1.8, 0.05, -9.0), 80.0, -10.0, "apt_living"], ["tenement", Vector3(-6.5, 0.05, -10.5), -150.0, -8.0, "apt_living2"],
		["tenement", Vector3(-31.8, 0.05, -9.0), 80.0, -12.0, "apt_kids"], ["tenement", Vector3(-34.5, 0.05, -10.5), -60.0, -8.0, "apt_kids2"],
		["tenement", Vector3(-37.5, 0.05, -9.0), 90.0, -18.0, "apt_bath"], ["tenement", Vector3(-20.0, 0.05, -9.0), 90.0, 4.0, "apt_yellow"]],
	"skyline": [["city", Vector3(0, 0.3, 7.0), 0.0, 4.0, "sky_park"], ["city", Vector3(68.5, 0.3, 0.0), 0.0, 2.0, "sky_street"]],
	"fix": [["deep", Vector3(-29.6, 0.05, -2.6), 70.0, -6.0, "lockers_shut"], ["deep", Vector3(-29.6, 0.05, -2.6), 70.0, -6.0, "lockers_open", "open_locker"],
		["maze", Vector3.ZERO, 0.0, -5.0, "breakers_off", "breakers"], ["maze", Vector3.ZERO, 0.0, -5.0, "breakers_some_up", "flip_two"]],
	"walk": [["city", Vector3(-13.5, 0.3, 0), -90.0, 2.0, "w01_park"], ["city", Vector3(0, 0.3, -30.0), 0.0, 3.0, "w02_avenue"],
		["city", Vector3(0, 0.3, -95.0), 0.0, 3.0, "w03_mural"], ["city", Vector3(30.0, 0.3, -118.0), -60.0, 4.0, "w04_cross"],
		["city", Vector3(44.0, 0.3, -133.0), 0.0, 2.0, "w05_arcade"], ["city", Vector3(44.0, 0.3, -172.0), 0.0, -2.0, "w06_arcade_end"],
		["city", Vector3(40.0, 0.3, -184.0), -30.0, -6.0, "w07_lido"], ["city", Vector3(80.0, 0.3, -192.0), 70.0, -8.0, "w08_lido_deep"],
		["city", Vector3(54.0, 0.3, -248.0), 0.0, 12.0, "w09_steps"], ["city", Vector3(55.0, 9.3, -286.0), 0.0, -4.0, "w10_playground"],
		["city", Vector3(55.0, 9.3, -322.0), 0.0, 2.0, "w11_meadow"], ["city", Vector3(62.0, 9.3, -375.0), -10.0, 6.0, "w12_hill"]],
	"walk2": [["city", Vector3(40.0, 0.3, -184.0), -30.0, -6.0, "w07_lido"], ["city", Vector3(80.0, 0.3, -192.0), 70.0, -8.0, "w08_lido_deep"],
		["city", Vector3(55.0, 9.3, -286.0), 0.0, -4.0, "w10_playground"], ["city", Vector3(55.0, 9.3, -322.0), 0.0, 2.0, "w11_meadow"]],
	"plaza": [["city", Vector3(0, 0.2, 24.0), 0.0, 6.0, "pz1_arrival"], ["city", Vector3(0, 0.2, 24.0), 0.0, 6.0, "pz2_flowing", "fountain_on"],
		["city", Vector3(10.0, 0.2, 14.0), 35.0, 2.0, "pz3_rotunda"], ["city", Vector3(-7.0, 0.2, 13.0), 160.0, -6.0, "pz4_bench"],
		["city", Vector3(4.0, 0.2, 9.0), -10.0, 30.0, "pz5_sky"], ["city", Vector3(-6.0, 0.2, 16.0), 200.0, 14.0, "pz7_sky_s"], ["city", Vector3(0, 0.2, -24.0), 180.0, 4.0, "pz6_back"]],
	"remember": [["remember", Vector3(0, 0.05, 6.0), 0.0, 1.0, "r01_entrance"], ["remember", Vector3(3.0, 0.05, -60.0), 0.0, 1.0, "r02_path"],
		["remember", Vector3(0, 0.05, -106.0), 0.0, 4.0, "r03_fountain"], ["remember", Vector3(-6.0, 0.05, -116.0), 230.0, -14.0, "r04_cups"],
		["remember", Vector3(0, 0.05, -186.0), 0.0, 2.0, "r05_gardens"], ["remember", Vector3(24.0, 0.05, -246.0), 0.0, -4.0, "r06_room"],
		["remember", Vector3(0, 0.05, -328.0), 0.0, 0.0, "r07_playground"], ["remember", Vector3(-22.0, 0.05, -342.0), 60.0, -2.0, "r08_swings"],
		["remember", Vector3(0, 0.05, -436.0), 0.0, 6.0, "r09_approach"], ["remember", Vector3(0, 0.05, -490.0), 0.0, 3.0, "r10_hub"],
		["remember", Vector3(20.0, 0.05, -500.0), -90.0, 2.0, "r11_corridor"], ["remember", Vector3(0, 0.05, -560.0), 0.0, 4.0, "r12_arch"]],
	"open": [["maze", Vector3(0, 0.05, 0), 45.0, 0.0, "o1_maze"], ["maze", Vector3(20, 0.05, 20), 200.0, 0.0, "o2_maze2"],
		["stilllife", Vector3(0, 0.05, -10.0), 0.0, 0.0, "o3_mall"], ["quiet", Vector3(0, 0.05, -14.0), 0.0, 0.0, "o4_corridor"],
		["blackout", Vector3(0, 0.05, -20.0), 0.0, 2.0, "o5_lane"], ["quiet", Vector3(0, 0.05, -44.0), -90.0, 0.0, "o6_garden_door"]],
	"backrooms": [["maze", Vector3(-32.6, 0.05, -170.0), 90.0, 0.0, "b01_wake"], ["maze", Vector3(-33.0, 0.05, -179.0), -135.0, -4.0, "b02_office"],
		["maze", Vector3(-15.0, 0.05, -158.5), 0.0, -6.0, "b03_office2"], ["maze", Vector3(-15.0, 0.05, -148.0), 180.0, 0.0, "b04_doors"],
		["maze", Vector3(-16.6, 0.05, -130.0), 90.0, -8.0, "b05_room207"], ["maze", Vector3(-15.0, 0.05, -108.0), 180.0, 2.0, "b06_hall"],
		["maze", Vector3(5.0, 0.05, -82.0), 160.0, 0.0, "b07_hall_mid"], ["maze", Vector3(-17.0, 0.05, -84.0), 149.0, 8.0, "b08_stairs"],
		["maze", Vector3(35.0, 0.05, -84.0), 180.0, 6.0, "b09_sky"], ["maze", Vector3(22.0, 0.05, -64.0), 180.0, 0.0, "b10_phone"],
		["maze", Vector3(19.5, 0.05, -52.0), 180.0, 4.0, "b11_exit"], ["maze", Vector3(19.5, 0.05, -38.0), 180.0, 0.0, "b12_last"],
		["maze", Vector3(19.5, 0.05, -5.0), 180.0, 0.0, "b13_rooms"], ["maze", Vector3(-6.75, 0.05, -100.0), 0.0, -6.0, "b14_chairs"],
		["maze", Vector3(2.0, 0.05, -92.0), 180.0, 0.0, "b15_door"], ["maze", Vector3(46.0, 0.05, -94.0), -90.0, 0.0, "b16_vending"],
		["maze", Vector3(-14.0, 0.05, -53.0), 170.0, -6.0, "b17_tv"]],
	"nochase": [["maze", Vector3.ZERO, 0.0, 2.0, "nc1_glass", "glass"], ["maze", Vector3.ZERO, 0.0, 0.0, "nc2_trail", "trail"],
		["stilllife", Vector3.ZERO, 0.0, 0.0, "nc3_restless", "restless"]],
	"deepwalk": [["deep", Vector3(-7.0, 0.05, 30.5), 10.0, 0.0, "d01_lobby"], ["deep", Vector3(-6.0, 0.05, 31.0), 180.0, 2.0, "d02_doors"],
		["deep", Vector3(0.5, 0.05, 20.6), 0.0, -4.0, "d03_window"], ["deep", Vector3(-17.5, 0.05, 25.2), 90.0, -4.0, "d04_changing"],
		["deep", Vector3(-24.0, 0.05, 24.0), 40.0, -4.0, "d05_showers"], ["deep", Vector3(-48.5, 0.05, 28.0), 90.0, -4.0, "d06_shallows"],
		["deep", Vector3(-88.0, 0.05, 32.5), -45.0, -6.0, "d07_shallows2"], ["deep", Vector3(-67.0, 0.05, 4.0), 0.0, 0.0, "d08_channel"],
		["deep", Vector3(-68.0, 0.05, -36.0), 20.0, 2.0, "d09_bigroom"], ["deep", Vector3(-64.0, 0.05, -50.0), 90.0, 0.0, "d10_horizon"],
		["deep", Vector3(-52.0, 0.05, -40.5), -14.0, 14.0, "d11_slide"], ["deep", Vector3(-104.0, 0.05, -50.0), 90.0, 2.0, "d12_outside"],
		["deep", Vector3(-104.0, 0.05, -50.0), -90.0, 4.0, "d13_back"], ["deep", Vector3(-36.5, 0.05, -32.0), 180.0, 0.0, "d14_last"],
		["deep", Vector3(-30.0, 0.05, -14.5), -90.0, -4.0, "d15_hall"]],
	"deepfix": [["deep", Vector3(-6.0, 0.05, 31.0), 180.0, 2.0, "d02_doors"], ["deep", Vector3(0.5, 0.05, 20.6), 0.0, -4.0, "d03_window"],
		["deep", Vector3(-88.0, 0.05, 32.5), -45.0, -6.0, "d07_shallows2"], ["deep", Vector3(-68.0, 0.05, -36.0), 20.0, 2.0, "d09_bigroom"]],
	"hotel": [["above", Vector3(-12.6, -3.55, 34.0), -90.0, 0.0, "a01_lobby"], ["above", Vector3(-4.0, -3.55, 34.0), -90.0, 0.0, "a02_corridor"],
		["above", Vector3(2.8, -3.55, 37.0), 180.0, -4.0, "a03_room"], ["above", Vector3(15.0, -3.55, 31.0), 0.0, 14.0, "a04_stairs"],
		["above", Vector3(13.0, 0.05, 31.0), 180.0, 0.0, "a05_roofhut"], ["above", Vector3(-1.0, 0.05, 33.0), 135.0, 0.0, "a06_terrace"],
		["above", Vector3(8.0, 0.05, 35.4), 180.0, -10.0, "a07_pool"], ["above", Vector3(5.0, 0.05, 23.0), 0.0, -4.0, "a08_bridge"],
		["above", Vector3(0.0, 0.05, 44.8), 180.0, -12.0, "a09_view"]],
	"blackout2": [["blackout", Vector3(-57.0, 0.05, 33.6), -30.0, 0.0, "bo01_station"], ["blackout", Vector3(-50.0, 0.05, 40.0), 160.0, -2.0, "bo02_canopy"],
		["blackout", Vector3(-64.0, 0.05, 37.5), 180.0, -4.0, "bo03_shop"], ["blackout", Vector3(-40.0, 0.05, 13.0), -90.0, 2.0, "bo04_road"],
		["blackout", Vector3(-22.0, 0.05, 21.0), 180.0, -4.0, "bo05_launderette"], ["blackout", Vector3(-8.0, 0.05, 13.0), -60.0, 0.0, "bo06_shelter"],
		["blackout", Vector3(0.0, 0.05, 12.0), 0.0, 0.0, "bo07_lane"]],
	"pattern2": [["pattern", Vector3(0, 0.05, -1.0), 0.0, 0.0, "p01_platform"], ["pattern", Vector3(-3.0, 0.05, -12.3), 90.0, -14.0, "p02_grout"],
		["pattern", Vector3(0, 0.05, -24.0), 0.0, 0.0, "p03_passage"], ["pattern", Vector3(0.6, 0.05, -57.0), -90.0, -2.0, "p04_poster"],
		["pattern", Vector3(0, 0.05, -48.0), 0.0, 0.0, "p05_passage_end"], ["pattern", Vector3(0, 0.05, -64.0), 0.0, 4.0, "p06_hall"],
		["pattern", Vector3(-4.6, 0.05, -71.0), 90.0, 6.0, "p07_pillar"], ["pattern", Vector3(-8.6, 0.05, -76.0), 90.0, 10.0, "p08_column"],
		["pattern", Vector3(0, 0.05, -86.0), 0.0, 10.0, "p09_board"], ["pattern", Vector3(0, 0.05, -106.0), 0.0, 4.0, "p10_core"],
		["pattern", Vector3(1.0, 0.05, -57.4), -90.0, -2.0, "p11_closeup"]],
	"stilllife2": [["stilllife", Vector3(-6.0, 0.05, 64.0), -20.0, 0.0, "s01_carpark"], ["stilllife", Vector3(-10.0, 0.05, 60.0), 160.0, 2.0, "s02_paymachine"],
		["stilllife", Vector3(20.0, 0.05, 45.0), 90.0, 0.0, "s03_carpark2"], ["stilllife", Vector3(-28.0, 0.05, 40.0), 90.0, -6.0, "s04_town"],
		["stilllife", Vector3(0, 0.05, 23.0), 0.0, 4.0, "s05_bridge"], ["stilllife", Vector3(0, 0.05, 4.0), 0.0, 2.0, "s06_doors"],
		["stilllife", Vector3(0, 0.05, -6.0), 180.0, 2.0, "s07_locked"]],
	"openspace2": [["openspace", Vector3(-3.0, 0.05, -112.0), 160.0, 0.0, "o01_busstop"], ["openspace", Vector3(0, 0.05, -138.0), 0.0, 2.0, "o02_crossing"],
		["openspace", Vector3(2.0, 0.05, -176.0), -20.0, 0.0, "o03_layby"], ["openspace", Vector3(0, 0.05, -205.0), 0.0, 18.0, "o04_pylons"],
		["openspace", Vector3(0, 0.05, -60.0), 0.0, 2.0, "o05_road"]],
	"quiet2": [["quiet", Vector3(0, 0.05, 92.0), 0.0, 4.0, "q01_bay"], ["quiet", Vector3(-6.0, 0.05, 90.0), -60.0, 2.0, "q02_ambulance"],
		["quiet", Vector3(3.0, 0.05, 74.0), 30.0, 0.0, "q03_foyer"], ["quiet", Vector3(0, 0.05, 60.0), 0.0, -4.0, "q04_street"],
		["quiet", Vector3(-1.0, 0.05, 16.0), -90.0, 0.0, "q05_cafe"], ["quiet", Vector3(-4.0, 0.05, 26.7), 90.0, 0.0, "q06_chapel"],
		["quiet", Vector3(0.0, 0.05, 46.0), 90.0, 0.0, "q07_lifts"], ["quiet", Vector3(0, 0.05, 4.0), 0.0, 0.0, "q08_outpatients"]],
	"cave": [["seabed", Vector3(2, 0.05, -128.0), 0.0, 4.0, "cave_mouth"], ["seabed", Vector3(2.5, 0.05, -150.0), 0.0, 0.0, "cave_tunnel"],
		["seabed", Vector3(2, 0.05, -172.0), 0.0, 3.0, "cave_chamber"]],
}


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--low"):
		Settings.quality = 0.0
		Settings.apply()
	Game.boot(self)
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(0.5).timeout
	var out: String = OS.get_cmdline_user_args()[0]
	var cur := ""
	for spec in SETS[OS.get_cmdline_user_args()[1]]:
		if spec[0] != cur:
			cur = spec[0]
			Game.hud.close_menu()
			Game.enter_zone(cur)
			Game.set_mode("game")
			Game.hud.set_fade(0.0)
			await get_tree().create_timer(1.0).timeout
			if OS.get_cmdline_user_args().has("--bright"):      # (review only: daylight on a night scene)
				for we in Game.zone.find_children("*", "WorldEnvironment", true, false):
					we.environment.ambient_light_energy = 1.4
					we.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
					we.environment.background_color = Color(0.45, 0.55, 0.7)
		var pl: Player = Game.player
		var at: Vector3 = spec[1]
		var yaw: float = deg_to_rad(spec[2])
		var act: String = spec[5] if spec.size() > 5 else ""
		if act == "fountain_on":
			Game.zone._change("fountain")
			Game.zone._change("lamps")
			await get_tree().create_timer(1.0).timeout
		if act == "open_locker":
			Game.zone._open_locker(true)
		if act == "breakers" or act == "flip_two":      # stand at the maze's breaker panel, facing it
			var wx: Transform3D = Game.zone._wing_xf
			at = wx * Vector3(20.5, 0.05, 0.0)
			var d: Vector3 = wx.basis * Vector3(1, 0, 0)
			yaw = atan2(-d.x, -d.z)
			if act == "flip_two":
				Game.zone._set_breaker(Game.zone._breakers[0], true)
				Game.zone._set_breaker(Game.zone._breakers[2], true)
		if act == "glass" or act == "trail":      # the power on: it at the glass; then the red trail back
			var mz: MazeZone = Game.zone
			var wx: Transform3D = mz._wing_xf
			if not Game.has_flag("maze_power"):
				mz._open_maint()
				mz._power_on()
				await get_tree().create_timer(3.5).timeout
			if act == "glass":
				at = wx * Vector3(9.3, 0.05, 0.6)
				var d: Vector3 = wx.basis * Vector3(0, 0, -1)
				yaw = atan2(-d.x, -d.z)
			else:
				pl.teleport(Transform3D(Basis(), mz.cell_center(mz._side_cell.x, mz._side_cell.y) + Vector3(0, 0.05, 0)))
				await get_tree().create_timer(0.5).timeout
				var c0: Vector2i = mz._way_path[0]
				var c1: Vector2i = mz._way_path[1]
				at = mz.cell_center(c0.x, c0.y) + Vector3(0, 0.05, 0)
				var d := mz.cell_center(c1.x, c1.y) - mz.cell_center(c0.x, c0.y)
				yaw = atan2(-d.x, -d.z)
		if act == "restless":      # a woken mannequin, looked away from, then looked at again
			var z: StillLifeZone = Game.zone
			var m: Mannequin = z._figures.filter(func(f): return f.has_meta("window")).front()
			for f in z._figures:
				f.hunting = true
			var mp: Vector3 = m.global_position
			at = Vector3(0, 0.05, mp.z + 0.6)
			pl.teleport(Transform3D(Basis(Vector3.UP, atan2(mp.x, 0.0)), at))      # facing away
			await get_tree().create_timer(5.0).timeout
			var d2 := mp - at
			yaw = atan2(-d2.x, -d2.z)
		pl.teleport(Transform3D(Basis(Vector3.UP, yaw), at))
		pl._pitch = deg_to_rad(spec[3])
		pl.head.rotation.x = pl._pitch
		pl.dread.set_values(0.0, 100.0)
		await get_tree().create_timer(0.8).timeout
		Game.hud.clear_text()
		if OS.get_cmdline_user_args().has("--clean"):      # (no HUD, no hands: just the place)
			Game.hud.visible = false
			Game.player.hands.visible = false
			for i in 3:
				await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/" + spec[4] + ".png")
	get_tree().quit()
