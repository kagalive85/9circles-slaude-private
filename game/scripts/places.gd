class_name Places
## Hand-placed locations: the road, reception, and the infirmary that serves as home.
static func prologue() -> Kit:
	var k := Kit.new(3); k.name = "road"; var r := k.rng; k.w = 60.; k.l = 90.; k.h = 20.
	k.M_FLOOR = Mats.surface("snow_02", .28, {"grime": .12, "tint": Color(.66, .74, .90), "rough_mul": .85, "b": "monastery_stone_floor", "decay": .1, "b_scale": .35}); k.M_WALL = Mats.surface("castle_brick_07", .3, {"grime": .7, "frost": .8, "tint": Color(.40, .42, .48), "height": 14.}); k.M_TRIM = Mats.surface("castle_brick_07", .5, {"frost": 1.2, "tint": Color(.5, .52, .58), "height": 90.}); k.M_WOOD = Mats.surface("dark_wood", .8, {"frost": .4, "tint": Color(.42, .34, .3)}); k.M_CEIL = k.M_TRIM
	k.box(k.M_FLOOR, Vector3(0, -.25, -45), Vector3(90, .5, 120))
	for i in 34: var s := -1. if i % 2 else 1.; Chambers.fir(k, Vector3(s * r.randf_range(4.5, 22), 0, -r.randf_range(0, 66)), r.randf_range(6, 12))
	# the facade: three storeys of windows, two of them lit
	var z := -78.
	k.box(k.M_WALL, Vector3(0, 7.5, z - 3), Vector3(46, 15, 6)); k.box(k.M_WALL, Vector3(0, 9.5, z - 2.2), Vector3(12, 19, 7)); k.box(k.M_TRIM, Vector3(0, 15.2, z), Vector3(46.6, .5, .7), false); k.box(k.M_TRIM, Vector3(0, 19.2, z + 1.3), Vector3(12.8, .5, .8), false)
	var dark := Mats.simple(Color(.01, .012, .02), .08); var lit := Mats.emissive(Color(1., .55, .2), 2.2)
	for fl in 3:
		for i in 14:
			var x := -20.5 + i * 3.15
			if absf(x) < 6.4: continue
			var on := (fl == 1 and i == 2) or (fl == 2 and i == 11) or (fl == 0 and i == 10); k.box(lit if on else dark, Vector3(x, 3. + fl * 4.4, z + .01), Vector3(1.3, 2.3, .06), false); k.box(k.M_TRIM, Vector3(x, 1.72 + fl * 4.4, z + .12), Vector3(1.8, .16, .3), false); k.box(k.M_TRIM, Vector3(x, 4.28 + fl * 4.4, z + .1), Vector3(1.8, .22, .24), false)
			for m: float in [-.33, .33]: k.box(k.M_TRIM, Vector3(x + m, 3. + fl * 4.4, z + .06), Vector3(.05, 2.3, .05), false)
			if on: var l := OmniLight3D.new(); l.light_color = Color(1., .6, .28); l.light_energy = 2.4; l.omni_range = 9.; l.position = Vector3(x, 3. + fl * 4.4, z + 1.2); k.add_child(l)
	for i in 3: k.box(lit, Vector3(-3.4 + i * 3.4, 12.5, z + 1.36), Vector3(1.2, 3.2, .06), false)
	var d := Door.new(); d.tag = {}; d.position = Vector3(0, .6, z + 1.42); k.add_child(d); d.build(k); d.unlock(); k.anchors.door = d; k.doors.append(d)
	for i in 4: k.box(k.M_TRIM, Vector3(0, .075 + i * .15, z + 4.3 - i * .7), Vector3(9. - i * .8, .15, 5.6 - i * .5), true, 0, .03)
	for s: float in [-1., 1.]: k.column(Vector3(s * 2.6, .6, z + 2.6), .34, 4.2); k.lamp(Vector3(s * 1.9, 3.1, z + 1.9), Color(1., .62, .28), 5., 13., "wooden_lantern_01", .2); k.box(k.M_TRIM, Vector3(s * 5.4, 1.4, -20), Vector3(1.1, 2.8, 1.1), true, 0, .05); k.prop("gothic_statue", Vector3(s * 5.4, 2.8, -20), 0. if s > 0 else 0., 1.1, false)
	k.box(k.M_TRIM, Vector3(0, 5., z + 2.3), Vector3(6.6, .6, 2.4), false, 0, .05); k.plaque("HOHENLEID", Vector3(0, 6., z + 1.4), Vector3(0, 0, 1), Vector2(6.6, 1.0)); k.plaque("SANATORIUM FOR DISORDERS OF THE CONSCIENCE", Vector3(0, 5.02, z + 3.53), Vector3(0, 0, 1), Vector2(5.8, .34))
	var m := DirectionalLight3D.new(); m.light_color = Color(.55, .68, 1.); m.light_energy = .6; m.rotation = Vector3(-.55, .8, 0); m.shadow_enabled = true; m.directional_shadow_max_distance = 80; m.light_volumetric_fog_energy = 1.5; k.add_child(m)
	k.mist(.22, 2.2, Color(.55, .64, .8), Vector3(70, 5, 100)); Fx.snow(k, Vector3(0, 13, -45), Vector3(26, .5, 48), 4200); k.finish(false); return k
static func reception() -> Kit:
	var k := Kit.new(11); k.name = "reception"; k.w = 16.; k.l = 26.; k.h = 6.; Chambers.skin(k, "worn_plaster_wall", "old_mosaic_floor", {"fs": .5, "wt": Color(.78, .70, .56), "wb": "dark_wood", "wbt": Color(.46, .34, .27), "wbs": .7, "decay": .14, "wet": .55}); var tags := [{"title": "THE LIFT", "sub": "DOWN ONLY", "color": Color(.25, .05, .04)}]
	k.shell([], Chambers.far(k, tags), Chambers.wins(k, 4), [], "coffer"); Chambers.put_wins(k, -1, 4, 3, 1.7, 2.6, 1.5, 7.); Chambers.put_doors(k, tags)
	k.box(k.M_WOOD, Vector3(3.2, .55, -9.), Vector3(5.2, 1.1, .9), true, 0, .03); k.box(k.M_WOOD, Vector3(3.2, 1.13, -9.), Vector3(5.5, .07, 1.1), false, 0, .02); k.box(k.M_WOOD, Vector3(5.6, .55, -10.6), Vector3(.8, 1.1, 2.6), true, 0, .03)
	k.prop("book_encyclopedia_set_01", Vector3(4.6, 1.17, -9.), .3, 1., false); k.box(Mats.surface("worn_plaster_wall", 2., {"tint": Color(.92, .86, .70), "grime": .1, "height": 90.}), Vector3(2.4, 1.19, -8.95), Vector3(.62, .035, .42), false, .08, .01); k.prop("tea_set_01", Vector3(1.3, 1.17, -9.1), .5, .8, false); k.anchors.register = Vector3(2.4, 0, -8.95); k.anchors.lamp = Vector3(3.5, 1.17, -8.95); k.anchors.gun = Vector3(5.5, 1.13, -10.4)
	for i in 5: k.prop("wooden_bookshelf_worn" if i % 2 else "vintage_wooden_drawer_01", Vector3(2.2 + i * 1.3, 0, -12.6), PI, 1.1)
	k.prop("vintage_telephone_wall_clock", Vector3(k.w * .5 - .2, 1.7, -8.), -PI * .5, 1., false); k.on_wall("wall_clock", Vector3(k.w * .5, 3.4, -11.), Vector3(-1, 0, 0), 1.8)
	k.prop("Sofa_01", Vector3(-5.6, 0, -7.), PI * .5); k.prop("ArmChair_01", Vector3(-4.2, 0, -10.4), .6); k.prop("side_table_01", Vector3(-6.4, 0, -10.), 0.); k.prop("potted_plant_04", Vector3(-6.9, 0, -3.4), .4, 1.4); k.prop("vintage_grandfather_clock_01", Vector3(-7.6, 0, -13.5), PI * .5); k.prop("marble_bust_01", Vector3(-7.2, 1., -17.), PI * .5, 1.2, false).add_to_group("watchers"); k.box(k.M_TRIM, Vector3(-7.2, .5, -17.), Vector3(.7, 1., .7), true, 0, .04); k.prop("wheelchair_01", Vector3(4.8, 0, -18.5), -2.2)
	for i in 3: Chambers.bench(k, Vector3(-3.6, 0, -16. - i * 2.6), PI, 4.2)
	for s: float in [-1., 1.]: k.on_wall("fancy_picture_frame_01", Vector3(k.w * .5, 1.8, -17. + s * 2.6), Vector3(-1, 0, 0), 1.7)
	k.plaque("ALL PATIENTS MUST SIGN", Vector3(3.2, 3.2, -k.l * .5 + .3), Vector3(0, 0, 1), Vector2(3., .4)) if false else k.plaque("ALL VISITORS MUST SIGN", Vector3(k.w * .5 - .03, 2.6, -9.6), Vector3(-1, 0, 0), Vector2(2.4, .34))
	k.lamp(Vector3(0, 3.7, -7.), Color(1., .75, .44), 5., 13., "Chandelier_02", .06, 1.2); k.lamp(Vector3(0, 3.7, -19.), Color(1., .68, .36), 3.4, 11., "Chandelier_02", .3, 1.2); k.lamp(Vector3(4.6, 1.75, -9.1), Color(1., .7, .36), 1.8, 5., "", .08); k.mist(.08); Fx.dust(k, Vector3(k.w, k.h, k.l)); k.finish(); return k
## Home. o: main (callbacks)
static func hq(m) -> Kit:
	var k := Kit.new(21); k.name = "infirmary"; k.w = 17.; k.l = 28.; k.h = 6.2; Chambers.skin(k, "worn_plaster_wall", "old_wooden_floor_01", {"fs": .5, "wt": Color(.80, .72, .60), "wb": "dark_wood", "wbt": Color(.48, .35, .28), "wbs": .7, "decay": .22, "wet": .15, "fr": .8}); var tags := [{"title": "THE LIFT", "sub": "NINE FLOORS. ONE DIRECTION.", "color": Color(.25, .05, .04)}]
	k.shell([], Chambers.far(k, tags), Chambers.wins(k, 5), Chambers.wins(k, 5), "beams"); Chambers.put_wins(k, -1, 5, 3, 1.7, 2.6, 1.5, 7.); Chambers.put_wins(k, 1, 5, 0); Chambers.put_doors(k, tags); var L := -k.w * .5; var R := k.w * .5; var T := func(b): return Game.tier(b)
	k.doors[0].locked = false; k.doors[0].remove_from_group("use"); Station.add(k, Vector3(0, 0, -k.l + .5), "Take the lift down", m.open_lift, 1.3)
	# bed nine
	Chambers.bed(k, Vector3(-6.8, 0, -3.2), PI * .5); k.prop("painted_wooden_nightstand", Vector3(L + .5, 0, -1.7), PI * .5); k.prop("vintage_oil_lamp", Vector3(L + .5, .62, -1.7), 0., 1., false); k.lamp(Vector3(L + .9, 1.15, -1.8), Color(1., .66, .3), 1.8, 5., "", .1); k.plaque("9", Vector3(L + .03, 2.1, -3.2), Vector3(1, 0, 0), Vector2(.5, .5)); k.anchors.bed = Vector3(-5.2, .05, -3.2); Station.add(k, Vector3(L + .8, 0, -2.0), "Read the journal", m.open_journal, .8)
	for i in 2: Chambers.bed(k, Vector3(6.9, 0, -2.6 - i * 2.6), -PI * .5); Chambers.curtain(k, Vector3(R - .1, 0, -3.9), Vector3(R - 2.6, 0, -3.9))
	# armoury
	k.prop("WoodenTable_03", Vector3(L + 1.2, 0, -9.4), PI * .5, 1.); k.prop("wooden_military_crate", Vector3(L + .8, 0, -7.2), PI * .5); k.prop("old_military_crate", Vector3(L + .8, 0, -11.8), 1.4); k.prop("sledgehammer_01", Vector3(L + .35, .0, -12.6), PI * .5, 1., false); k.plaque("ARMOURY", Vector3(L + .03, 3.9, -9.4), Vector3(1, 0, 0), Vector2(2.6, .5)); var gi := 0
	for w in Game.save.weapons: var g := Viewmodel.build_gun(w); g.position = Vector3(L + .16, 1.75 + (gi / 3) * .36, -8.3 - (gi % 3) * .95); g.rotation = Vector3(0, 0, PI * .5) if false else Vector3.ZERO; k.add_child(g); gi += 1
	k.box(k.M_WOOD, Vector3(L + .06, 2.1, -9.3), Vector3(.05, 1.3, 3.4), false, 0, .02); k.lamp(Vector3(L + 2.2, 3.0, -9.4), Color(1., .68, .34), 4., 8., "hanging_industrial_lamp", .05, 1.4)
	if T.call("armoury") >= 2: k.prop("Barrel_01", Vector3(L + .7, 0, -13.4), .3); k.prop("wooden_military_crate", Vector3(L + .8, .52, -7.2), 1.7, .8, false)
	Station.add(k, Vector3(L + 2.6, 0, -9.3), "Speak with Knell", m.open_station.bind("armoury")).person("knell", {}, "work", PI * .5)
	for q in [["hatchet", .0, .5], ["old_gas_mask", .35, 1.], ["rusted_hacksaw", -.45, .2], ["machete", .75, 1.4]]: k.prop(q[0], Vector3(L + 1.2, k.anchors.get("bench", .78), -9.4 + q[1] * 1.3), q[2], 1., false)
	# dispensary
	k.prop("GothicCabinet_01", Vector3(R - .4, 0, -9.9), -PI * .5); k.prop("vintage_cabinet_01", Vector3(R - .4, 0, -8.2), -PI * .5); k.prop("painted_wooden_cabinet", Vector3(R - .4, 0, -11.8), -PI * .5); k.prop("WoodenTable_01", Vector3(R - 2.4, 0, -12.6), 0.); k.prop("chemistry_set", Vector3(R - 2.4, .8, -12.6), .2, 1., false); k.plaque("DISPENSARY", Vector3(R - .03, 3.9, -9.8), Vector3(-1, 0, 0), Vector2(2.8, .5), Color(.93, .9, .8), Color(.06, .2, .14)); k.lamp(Vector3(R - 2.2, 3.0, -9.8), Color(1., .78, .5), 4., 8., "hanging_industrial_lamp", .05, 1.4)
	for i in 3 + T.call("dispensary") * 3: Fx.jar(k, Vector3(R - .5, [1.52, 1.52, 1.95][i % 3] if false else 1.9, -7.7 - i * .3), .55, i % 3 == 0, Color(1., .5, .2))
	Station.add(k, Vector3(R - 2.7, 0, -9.6), "Speak with Sister Perpetua", m.open_station.bind("dispensary")).person("perpetua", {"cloth": Color(.62, .60, .56)}, "idle", -PI * .5)
	# records
	for i in 3 + T.call("records"): k.prop("wooden_bookshelf_worn", Vector3(L + .35, 0, -16. - i * 1.45), PI * .5, 1.2)
	k.prop("metal_office_desk", Vector3(L + 3.4, 0, -18.4), PI * .5); k.prop("vintage_oil_lamp", Vector3(L + 3.4, .78, -17.8), 0., 1., false); k.lamp(Vector3(L + 3.4, 1.35, -17.8), Color(1., .7, .36), 2.4, 6., "", .07); k.plaque("RECORDS", Vector3(L + .03, 3.9, -18.), Vector3(1, 0, 0), Vector2(2.4, .5), Color(.93, .9, .8), Color(.2, .14, .06)); Station.add(k, Vector3(L + 2.2, 0, -18.4), "Speak with Mina Aschenbrand", m.open_station.bind("records")).person("mina", {"gown": Color(.16, .20, .20)}, "idle", -PI * .5)
	for q in [["round_spectacles", -.5, .4], ["pocket_watch", -.2, 1.], ["cigarette_case", .1, .3], ["vintage_lighter", .25, 2.]]: k.prop(q[0], Vector3(L + 3.4, .78, -18.4 + q[1]), q[2], 1., false)
	k.prop("standing_chalkboard_01", Vector3(L + 2.2, 0, -21.4), .7); k.on_wall("ornate_mirror_01", Vector3(R, 1.7, -14.9), Vector3(-1, 0, 0), 1.)
	# kennel
	k.plaque("KENNEL", Vector3(R - .03, 3.6, -17.4), Vector3(-1, 0, 0), Vector2(2., .45)); var kt: int = T.call("kennel")
	if kt > 0: k.prop("wicker_basket_01", Vector3(R - 1.0, 0, -16.6), .4, 1.6, false); k.prop("wooden_bucket_01", Vector3(R - .6, 0, -18.4), 1.); k.lamp(Vector3(R - 1.4, 2.8, -17.4), Color(1., .64, .3), 3., 6., "wooden_lantern_01", .1); k.anchors.beast = Vector3(R - 2.2, .1, -17.0)
	else: k.prop("wooden_crate_01", Vector3(R - 1., 0, -16.6), .4); k.prop("wooden_crate_01", Vector3(R - 1.1, 0, -17.8), 1.1); k.prop("wine_barrel_01", Vector3(R - .7, 0, -18.9), 0.)
	Station.add(k, Vector3(R - .7, 0, -17.6), "The kennel", m.open_station.bind("kennel"), 1.2)
	# chapel of ease
	k.plaque("CHAPEL OF EASE", Vector3(R - .03, 3.6, -23.6), Vector3(-1, 0, 0), Vector2(2.6, .4), Color(.8, .7, .5), Color(.1, .05, .03)); var ct: int = T.call("chapel")
	if ct > 0:
		k.box(k.M_TRIM, Vector3(R - .8, .5, -23.6), Vector3(.9, 1., 2.4), true, 0, .05); k.lamp(Vector3(R - 1.3, 1.9, -23.6), Color(1., .5, .2), 3.4, 7., "", .3); k.prop("gothic_statue", Vector3(R - .6, 1., -23.6), -PI * .5, .8, false).add_to_group("watchers")
		for i in 3 + ct * 3: k.prop("wooden_candlestick", Vector3(R - .95, 1., -24.6 + i * .2), 0., .8, false); Fx.candle(k, Vector3(R - .95, 1.3, -24.6 + i * .2))
	else: k.prop("painted_wooden_bench", Vector3(R - .8, 0, -23.), -PI * .5); k.prop("gothic_statue", Vector3(R - 1.3, .25, -24.8), 1.2, .8, false, Vector3(1.3, 0, .2))
	Station.add(k, Vector3(R - 1., 0, -23.6), "The Chapel of Ease", m.open_station.bind("chapel"), 1.2)
	# boiler house
	k.plaque("BOILER HOUSE", Vector3(L + .03, 3.6, -25.4), Vector3(1, 0, 0), Vector2(2.4, .4)); k.prop("barrel_stove", Vector3(L + 1.2, 0, -25.2), PI * .5, 1.3); k.prop("modular_industrial_pipes_01", Vector3(L + .4, 0, -26.6), PI * .5, 1., false)
	if T.call("boiler") > 0: k.lamp(Vector3(L + 2., .9, -25.2), Color(1., .42, .12), 4.5, 8., "", .45); Sfx.loop_at("fire", k, Vector3(L + 1.2, 1., -25.2), -6.)
	Station.add(k, Vector3(L + 1.4, 0, -25.2), "The boiler", m.open_station.bind("boiler"))
	# hearth: the middle of the room is for sitting down
	k.prop("Sofa_01", Vector3(-1.4, 0, -11.4), 0.); k.prop("ArmChair_01", Vector3(2.2, 0, -12.6), -1.9); k.prop("Rockingchair_01", Vector3(-3.4, 0, -13.4), 1.4); k.prop("side_table_01", Vector3(1.4, 0, -10.9), 0.); k.prop("stone_fire_pit", Vector3(0, 0, -14.4), 0., 1.1); Fx.fire(k, Vector3(0, .35, -14.4), 1.1); k.lamp(Vector3(0, .9, -14.4), Color(1., .46, .16), 5.5, 10., "", .4); Sfx.loop_at("fire", k, Vector3(0, .5, -14.4), -4.); k.prop("side_table_01", Vector3(3.6, 0, -15.), 0.); k.prop("vintage_radio_transceiver", Vector3(3.6, .62, -15.), -.6, 1., false); Station.add(k, Vector3(3.6, 0, -15.), "Change the record", m.gramophone, .8)
	Station.add(k, Vector3(-2., 0, -k.l + 1.), "Examine the framed case list", m.open_cases, 1.6); k.on_wall("hanging_picture_frame_02", Vector3(-3.2, 1.8, -k.l), Vector3(0, 0, 1), 1.8); k.on_wall("wall_clock", Vector3(3.2, 3.3, -k.l), Vector3(0, 0, 1), 1.8)
	for i in 2: k.lamp(Vector3(0, 4.3, -7. - i * 14.), Color(1., .72, .4), 4.4, 12., "Chandelier_02", .06, 1.6)
	for i in Game.save.souls.size(): var c: Color = Data.SOULS[Game.save.souls[i]].col; Fx.jar(k, Vector3(1.2 + i * .45, .62, -10.9), .9, true, c)
	k.mist(.05); Fx.dust(k, Vector3(k.w, k.h, k.l)); k.finish(); return k
