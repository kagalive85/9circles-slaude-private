#!/usr/bin/env python3
"""Download the CC0 Poly Haven scans used by the game (see docs/CREDITS.md)."""
import json, os, sys, urllib.request, concurrent.futures as cf
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets")
TEX2K = """worn_plaster_wall decrepit_wallpaper damaged_plaster long_white_tiles dirty_tiles old_linoleum_flooring_01
old_mosaic_floor herringbone_parquet cracked_concrete_wall castle_brick_07 monastery_stone_floor snow_02
rusty_metal_02 worn_tile_floor concrete_floor_damaged_01 rock_wall_08 old_wooden_floor_01""".split()
TEX1K = "rust_coarse_01 metal_plate brown_leather fabric_leather_02 dark_wood marble_01 denim_fabric".split()
MODELS = """wheelchair_01 vintage_crutches_01 medical_box old_bed_frame GothicBed_01 GothicCabinet_01 GothicCommode_01
bolt_action_rifle_7_62 service_pistol stick_grenade hatchet sledgehammer_01 old_gas_mask vintage_grandfather_clock_01 wall_clock
painted_wooden_bench painted_wooden_cabinet painted_wooden_cabinet_02 painted_wooden_chair_01 painted_wooden_nightstand
WoodenChair_01 WoodenTable_01 WoodenTable_03 dining_table metal_stool_01 metal_office_desk Lantern_01 vintage_oil_lamp
wooden_lantern_01 brass_candleholders wooden_candlestick lantern_chandelier_01 Chandelier_02 hanging_industrial_lamp
industrial_wall_sconce caged_hanging_light vintage_telephone_wall_clock vintage_radio_transceiver vintage_microscope
chemistry_set wooden_bookshelf_worn book_encyclopedia_set_01 vintage_suitcase vintage_cabinet_01
vintage_wooden_drawer_01 gothic_statue marble_bust_01 horse_statue_01 ornate_mirror_01 fancy_picture_frame_01
hanging_picture_frame_01 hanging_picture_frame_02 potted_plant_04 dead_tree_trunk dead_tree_trunk_02
pine_roots boulder_01 rock_07 rock_moss_set_01 large_iron_gate large_castle_door modular_industrial_pipes_01
barrel_stove wooden_crate_01 wooden_military_crate old_military_crate wine_barrel_01 wooden_bucket_01 wicker_basket_01
standing_chalkboard_01 round_spectacles pocket_watch vintage_pocket_watch cigarette_case bull_head Barrel_01 street_rat
tree_stump_01 stone_fire_pit wooden_stool_01 Rockingchair_01 Sofa_01 ArmChair_01 side_table_01 utility_box_01
rusted_hacksaw machete ornate_medieval_dagger vintage_lighter worn_metal_rack mantel_clock_01 tea_set_01""".split()
def get(url):
    for i in range(4):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch"}), timeout=60) as r: return r.read()
        except Exception as e: err = e
    raise err
def save(url, path):
    if os.path.exists(path): return
    os.makedirs(os.path.dirname(path), exist_ok=True); open(path, "wb").write(get(url))
def tex(a, res):
    f = json.loads(get(f"https://api.polyhaven.com/files/{a}"))
    for k, n in (("Diffuse", "albedo"), ("nor_gl", "normal"), ("arm", "arm")):
        save(f[k][res]["jpg"]["url"], f"{ROOT}/tex/{a}/{n}.jpg")
def model(a):
    f = json.loads(get(f"https://api.polyhaven.com/files/{a}"))["gltf"]["1k"]["gltf"]
    d = f"{ROOT}/props/{a}"; save(f["url"], f"{d}/{a}.gltf")
    for k, v in f["include"].items(): save(v["url"], f"{d}/{k}")
def hdri(a): save(json.loads(get(f"https://api.polyhaven.com/files/{a}"))["hdri"]["2k"]["hdr"]["url"], f"{ROOT}/sky/{a}.hdr")
jobs = [(tex, t, "2k") for t in TEX2K] + [(tex, t, "1k") for t in TEX1K] + [(model, m) for m in MODELS] + [(hdri, "kloppenheim_07_puresky"), (hdri, "qwantani_moonrise_puresky")]
with cf.ThreadPoolExecutor(12) as ex:
    fs = {ex.submit(j[0], *j[1:]): j for j in jobs}
    for f in cf.as_completed(fs):
        if f.exception(): print("FAIL", fs[f][1:], repr(f.exception()))
