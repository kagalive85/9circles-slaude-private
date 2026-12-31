"""Creature factory. Morphs a CC0 MakeHuman body into a monster, rigs it, bakes CC0 Mesh2Motion clips.
usage: blender -b --python creatures.py -- <name> [--render out.png]
"""
import bpy, bmesh, sys, os, math, random, importlib
import numpy as np
from mathutils import Vector, Matrix, Quaternion, noise

argv = sys.argv[sys.argv.index("--") + 1:]
NAME = argv[0]
RENDER = argv[argv.index("--render") + 1] if "--render" in argv else None
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "game", "assets", "creatures")
CLIPS = "/opt/assets/m2md/human/animations"
importlib.import_module("bl_ext.user_default.mpfb")
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService
from bl_ext.user_default.mpfb.services.locationservice import LocationService
UD = LocationService.get_user_data()

SPEC = {
 # stretch: bone -> (length factor, thickness factor)
 "unadmitted": dict(macro=dict(gender=.9, age=.75, muscle=.25, weight=.12, height=.5), skin="skins/naim_abbassi_zombie_skin",
    stretch={"neck_01": (1.35, .8), "lowerarm": (1.18, .8), "hand": (1.25, .85), "spine_02": (1.08, .82), "spine_01": (1.0, .78)},
    smear=26, gown=(.62, 1.44), clips="idle=zombie-idle walk=zombie-walk run=zombie-run attack=zombie-scratch attack2=melee-hook rise=zombie-rise scream=zombie-yell hit=hit-chest hit2=hit-head stagger=dizzy death=death-a death2=death-b"),
 "orderly": dict(macro=dict(gender=1, age=.5, muscle=.95, weight=.72, height=.72), skin="skins/bobby_03_grey_skinned_person",
    clothes=["male_worksuit01", "shoes04"], stretch={"upperarm": (1.12, 1.18), "lowerarm": (1.12, 1.22), "hand": (1.25, 1.2), "neck_01": (.8, 1.35), "head": (1.0, .86)},
    smear=0, eyes=False, stitched=True, clips="idle=one-hand-weapon-idle walk=walk-large run=jog attack=sword-regular-a attack2=two-handed-overhead-slam attack3=one-hand-slash-combo block=weapon-block hit=hit-chest hit2=hit-head stagger=dizzy death=death-c death2=death-b scream=angry"),
 "usher": dict(macro=dict(gender=1, age=.6, muscle=.3, weight=.2, height=.95), skin="skins/old_caucasian_male",
    clothes=["male_elegantsuit01", "shoes02"], stretch={"neck_01": (2.6, .62), "upperarm": (1.35, .8), "lowerarm": (1.5, .75), "hand": (1.45, .8), "calf": (1.18, .85), "thigh": (1.12, .85)},
    smear=0, maw=True, eyes=False, clips="idle=idle-subtle walk=walk-formal run=run-stealth attack=spell-simple-shoot attack2=overhandthrow windup=spell-simple-idle hit=hit-chest hit2=hit-head stagger=dizzy death=death-d death2=death-a scream=insult"),
 "novice": dict(macro=dict(gender=.2, age=.65, muscle=.2, weight=.1, height=.7), skin="skins/reizibarrientos_white_walker_skin",
    clothes=["donitz_monk_robe", "donitz_monk_robe_hood"], stretch={"lowerarm": (1.25, .7), "hand": (1.6, .7), "neck_01": (1.25, .8)},
    smear=60, eyes=False, clips="idle=levitate-idle walk=levitate-idle run=glide attack=spell-simple-shoot attack2=two-hand-blast windup=power-up pray=pray hit=hit-chest hit2=hit-head stagger=dizzy death=death-spin-rm death2=death-b scream=levitate-entrance"),
 "bedridden": dict(macro=dict(gender=.8, age=.85, muscle=.35, weight=.02, height=.5), skin="skins/sohh_female_zombie_skin",
    stretch={"upperarm": (1.45, .8), "lowerarm": (1.7, .75), "hand": (1.6, .85), "neck_01": (1.7, .8), "spine_01": (1.25, .7), "spine_02": (1.25, .72)},
    smear=0, maw=True, cutlegs=True, gown=(.95, 1.44), clips="idle=crawl walk=crawl run=crawl attack=attack-ground-pound attack2=zombie-scratch hit=hit-head hit2=hit-chest stagger=tired-kneeling death=death-b death2=death-c scream=zombie-yell"),
 "dropsical": dict(macro=dict(gender=.7, age=.8, muscle=.3, weight=1.0, height=.55), skin="skins/onlytheghosts_old_eurasian_male",
    stretch={"spine_01": (1.05, 1.5), "spine_02": (1.05, 1.42), "pelvis": (1.0, 1.35), "spine_03": (1.0, 1.15), "thigh": (.92, 1.25), "head": (1, .85), "neck_01": (.6, 1.5)},
    smear=18, blisters=60, gown=(.72, 1.44), clips="idle=idle-hurt walk=walk-injured run=drunk-walk attack=attack-ground-pound attack2=push hit=hit-chest hit2=hit-head stagger=dizzy death=death-c death2=death-b scream=zombie-yell"),
 "visitor": dict(macro=dict(gender=.5, age=.9, muscle=.75, weight=.08, height=.95), skin="skins/onlytheghosts_old_eurasian_female", scale=2.05,
    stretch={"upperarm": (1.75, .78), "lowerarm": (2.1, .72), "hand": (2.0, .95), "neck_01": (3.0, .7), "thigh": (1.15, .8), "calf": (1.4, .75), "spine_01": (1.1, .75), "spine_02": (1.15, .8), "head": (1.12, 1.0)},
    smear=0, maw=True, bigmaw=True, sacs=True, gown=(.8, 1.44), eyes=False,
    clips="idle=zombie-idle-2 walk=walk-stealth run=zombie-run crawl=crawl attack=attack-ground-pound attack2=two-handed-horizontal-swing attack3=zombie-scratch leap=jump-attack jump=jump-start air=jump-air land=land-three-point hit=hit-chest hit2=hit-head stagger=tired-kneeling death=death-b death2=death-c scream=zombie-yell"),
 "registrar": dict(macro=dict(gender=1, age=.95, muscle=.35, weight=.15, height=1.0), skin="skins/old_caucasian_male", scale=2.2,
    clothes=["donitz_monk_robe"], stretch={"neck_01": (2.2, .75), "upperarm": (1.45, .8), "lowerarm": (1.6, .75), "hand": (1.7, .85), "head": (1.05, 1.0)},
    smear=0, maw=True, eyes=False, crown=True, arms=2,
    clips="idle=levitate-idle walk=levitate-idle run=glide attack=two-handed-overhead-slam attack2=two-hand-blast attack3=two-handed-horizontal-swing cast=spell-simple-shoot windup=power-up summon=levitate-entrance hit=hit-chest hit2=hit-head stagger=tired-kneeling death=death-b death2=death-c scream=insult"),
 # people at the sanatorium
 "perpetua": dict(macro=dict(gender=0, age=.55, muscle=.45, weight=.4, height=.55, african=1), skin="skins/middleage_african_female", clothes=["donitz_monk_robe", "donitz_monk_robe_hood_down"], stretch={}, smear=0,
    clips="idle=idle-subtle talk=idle-talking work=idle-foldarms"),
 "knell": dict(macro=dict(gender=1, age=.8, muscle=.7, weight=.65, height=.6), skin="skins/old_caucasian_male", clothes=["male_worksuit01", "shoes04"], stretch={}, smear=0, onehand=True,
    clips="idle=idle-subtle talk=idle-talking work=hammering"),
 "mina": dict(macro=dict(gender=0, age=.4, muscle=.35, weight=.3, height=.45), skin="skins/middleage_caucasian_female", clothes=["shoes01"], gown=(.42, 1.44), stretch={}, smear=0, hair="bob01",
    clips="idle=idle-subtle talk=idle-talking work=sitting-writing"),
 "quenstedt": dict(macro=dict(gender=1, age=.7, muscle=.4, weight=.4, height=.75), skin="skins/middleage_caucasian_male", clothes=["male_elegantsuit01", "shoes02"], stretch={}, smear=0, hair="short02",
    clips="idle=idle-foldarms talk=idle-talking walk=walk-formal"),
}
S = SPEC[NAME]
random.seed(NAME)
SIDES = ("_l", "_r")

def log(*a): print("##", *a, flush=True)

def apply_shapekeys(o):
    if o.data.shape_keys:
        bpy.context.view_layer.objects.active = o
        o.shape_key_add(name="mix", from_mix=True)
        for k in list(o.data.shape_keys.key_blocks)[:-1]: o.shape_key_remove(k)
        o.shape_key_remove(o.data.shape_keys.key_blocks[0])

def apply_mods(o):
    dg = bpy.context.evaluated_depsgraph_get()
    for m in list(o.modifiers):
        if m.type == "ARMATURE": o.modifiers.remove(m)
        elif m.type == "SUBSURF": o.modifiers.remove(m)
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    o.modifiers.clear(); o.data = me

def coords(o):
    a = np.empty(len(o.data.vertices) * 3); o.data.vertices.foreach_get("co", a); return a.reshape(-1, 3)
def setcoords(o, a): o.data.vertices.foreach_set("co", a.ravel()); o.data.update()

def weights(o, bones):
    w = np.zeros((len(o.data.vertices), len(bones))); ix = {o.vertex_groups[b].index: i for i, b in enumerate(bones) if b in o.vertex_groups}
    for v in o.data.vertices:
        for g in v.groups:
            if g.group in ix: w[v.index, ix[g.group]] = g.weight
    s = w.sum(1, keepdims=True); s[s == 0] = 1
    return w / s

def tex_material(name, path, size=1024):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = .6
    if path:
        im = bpy.data.images.load(path)
        if im.size[0] > size: im.scale(size, size)
        im.file_format = "PNG"; im.pack()
        t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = im
        m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
        if name.startswith(("cloth", "hair")):
            m.node_tree.links.new(t.outputs["Alpha"], b.inputs["Alpha"]); m.blend_method = "CLIP"
    return m

def find_tex(folder):
    for f in os.listdir(folder):
        if f.endswith(".mhmat"):
            for l in open(os.path.join(folder, f), errors="ignore"):
                p = l.split()
                if len(p) > 1 and p[0].lower() == "diffusetexture":
                    q = os.path.join(folder, " ".join(p[1:]))
                    if os.path.exists(q): return q
    c = [f for f in os.listdir(folder) if f.lower().endswith((".png", ".jpg", ".jpeg")) and "normal" not in f.lower()]
    return os.path.join(folder, c[0]) if c else None

# ------------------------------------------------------------------ body
bpy.ops.wm.read_factory_settings(use_empty=True)
macro = TargetService.get_default_macro_info_dict()
m = dict(S["macro"]); afr = m.pop("african", None)
macro.update({k: v for k, v in m.items()})
if afr: macro["race"] = {"asian": 0, "caucasian": 0, "african": 1}
body = HumanService.create_human(mask_helpers=True, macro_detail_dict=macro)
body.name = "body"
parts = [body]
def add(kind, folder, atype, matname, size=1024):
    d = os.path.join(UD, kind, folder); f = [x for x in os.listdir(d) if x.endswith(".mhclo")][0]
    o = HumanService.add_mhclo_asset(os.path.join(d, f), body, asset_type=atype, subdiv_levels=0, material_type="NONE", set_up_rigging=True, interpolate_weights=True, import_subrig=False, import_weights=True)
    o.data.materials.clear(); o.data.materials.append(tex_material(matname, find_tex(d), size)); parts.append(o); return o
rig = HumanService.add_builtin_rig(body, "game_engine")
rig.name = "rig"
for i, c in enumerate(S.get("clothes", [])): add("clothes", c, "Clothes", f"cloth{i}")
if S.get("eyes", True): add("eyes", "high-poly", "Eyes", "eyes", 512)
if S.get("hair"): add("hair", S["hair"], "Hair", "hair")
add("teeth", "teeth_base", "Teeth", "teeth", 512)
full = None
if S.get("arms"):   # the robe masks the arms out of the body, so keep an unmasked copy to cut them from
    full = body.copy(); full.data = body.data.copy(); full.name = "full"; bpy.context.collection.objects.link(full); parts.append(full)
    for md in list(full.modifiers):
        if md.type == "MASK" and "elete" in (md.name + md.vertex_group): full.modifiers.remove(md)
for o in parts: log(o.name, [(q.name, q.type, getattr(q, "vertex_group", "")) for q in o.modifiers])
for o in parts: apply_shapekeys(o)
for o in parts:
    mw = o.matrix_world.copy(); apply_mods(o); o.parent = None; o.data.transform(mw); o.matrix_world = Matrix()
bpy.context.view_layer.objects.active = rig; rig.select_set(True); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
body.data.materials.clear(); body.data.materials.append(tex_material("skin", find_tex(os.path.join(UD, S["skin"])), 2048))
for p in body.data.polygons: p.material_index = 0
log("parts", [(o.name, len(o.data.vertices)) for o in parts])

bones = [b.name for b in rig.data.bones]
W = {o.name: weights(o, bones) for o in parts}
head0 = {b.name: np.array(b.head_local) for b in rig.data.bones}
tail0 = {b.name: np.array(b.tail_local) for b in rig.data.bones}
par = {b.name: (b.parent.name if b.parent else None) for b in rig.data.bones}
main_child = {}
for b in bones:
    ch = [c for c in bones if par[c] == b]
    pref = {"hand_l": "middle_01_l", "hand_r": "middle_01_r", "pelvis": "spine_01", "spine_03": "neck_01"}.get(b)
    main_child[b] = pref if pref in ch else (ch[0] if len(ch) == 1 else None)

# ------------------------------------------------------------------ limb reshaping
def fac(b):
    st = S["stretch"]
    base = b[:-2] if b.endswith(SIDES) else b
    if base in st: return st[base]
    if b in st: return st[b]
    if "hand" in st and any(base.startswith(f) for f in ("index", "middle", "ring", "pinky", "thumb")): return (st["hand"][0], st["hand"][1])
    return (1., 1.)
seg = {b: ((head0[main_child[b]] if main_child[b] else tail0[b]) - head0[b]) for b in bones}
newhead = {}
for b in bones:   # parents come first
    p = par[b]
    if p is None: newhead[b] = head0[b].copy(); continue
    d = seg[p]; L = np.linalg.norm(d); u = d / L; rel = head0[b] - head0[p]; al = rel @ u; pr = rel - al * u
    ln, th = fac(p); newhead[b] = newhead[p] + u * al * ln + pr * (th if b != main_child[p] else 1)
def reshape(o):
    v = coords(o); w = W[o.name]; out = np.zeros_like(v); tot = w.sum(1)
    for i, b in enumerate(bones):
        wi = w[:, i:i + 1]
        if wi.max() <= 0: continue
        d = seg[b]; u = d / np.linalg.norm(d); rel = v - head0[b]; al = (rel @ u)[:, None]; pr = rel - al * u
        ln, th = fac(b); out += wi * (newhead[b] + u * al * ln + pr * th)
    out[tot == 0] = v[tot == 0]; setcoords(o, out)
if S["stretch"]:
    for o in parts: reshape(o)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = rig.data.edit_bones
    for b in eb: b.use_connect = False
    for b in bones:
        t = tail0[b] - head0[b]; eb[b].head = Vector(newhead[b]); eb[b].tail = Vector(newhead[b] + t * fac(b)[0])
    bpy.ops.object.mode_set(mode="OBJECT")
headB = newhead if S["stretch"] else head0

# ------------------------------------------------------------------ gore mask (vertex colour R), anatomy edits
def mask_layer(o):
    a = o.data.color_attributes.get("Col") or o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    o.data.color_attributes.active_color = a; o.data.color_attributes.render_color_index = 0; return a
G = {o.name: np.zeros(len(o.data.vertices)) for o in parts}
def nbrs(o):
    e = np.empty(len(o.data.edges) * 2, int); o.data.edges.foreach_get("vertices", e); return e.reshape(-1, 2)
def smooth(o, sel, it):
    v = coords(o); e = nbrs(o); n = len(v); deg = np.zeros(n); np.add.at(deg, e[:, 0], 1); np.add.at(deg, e[:, 1], 1); deg[deg == 0] = 1
    for _ in range(it):
        s = np.zeros_like(v); np.add.at(s, e[:, 0], v[e[:, 1]]); np.add.at(s, e[:, 1], v[e[:, 0]])
        v += (s / deg[:, None] - v) * sel[:, None] * .6
    setcoords(o, v)

v = coords(body); ihead = bones.index("head"); wh = W["body"][:, ihead]
hc = v[wh > .9]; hmin, hmax = hc.min(0), hc.max(0); hs = hmax - hmin   # -Y is forward
fx = (v[:, 0] - (hmin[0] + hmax[0]) / 2) / hs[0] * 2; fy = (v[:, 1] - hmin[1]) / hs[1]; fz = (v[:, 2] - hmin[2]) / hs[2]
face = np.clip(wh * 1.5 - .5, 0, 1) * np.clip(1.5 - fy * 2.4, 0, 1)
if S["smear"]:
    keep = face * np.clip((.86 - fz) * 6, 0, 1); smooth(body, keep, S["smear"])
    G["body"] += .55 * keep * np.clip(1 - np.abs(fz - .28) * 9, 0, 1) * np.clip(1 - np.abs(fx) * 1.6, 0, 1)
if S.get("stitched"):   # eyes sewn shut: sink and scar
    for sx in (-.38, .38):
        d = np.exp(-(((fx - sx) / .2) ** 2 + ((fz - .56) / .06) ** 2)) * (fy < .4) * (wh > .5)
        v = coords(body); v[:, 1] += d * hs[1] * .05; setcoords(body, v); G["body"] = np.maximum(G["body"], d * .9)

teeth_pts = []
if S.get("maw"):
    # vertical split from brow to sternum, peeled open
    v = coords(body); wide = .55 if S.get("bigmaw") else .34; lo = -.25 if S.get("bigmaw") else -.02; hi = .86
    c = np.clip((fz - lo) / (hi - lo), 0, 1); prof = np.sin(c * math.pi) ** .7
    near = (fy < .42) & (fz > lo) & (fz < hi) & ((wh + W["body"][:, bones.index("neck_01")]) > .5)
    k = np.where(near, np.exp(-(fx / (wide * 1.25)) ** 2) * prof, 0)
    side = np.where(fx >= 0, 1., -1.)
    v[:, 0] += side * k * hs[0] * wide * .33; v[:, 1] += np.exp(-(fx / (wide * .5)) ** 2) * k * hs[1] * .42 - k * hs[1] * .1 * (np.abs(fx) > wide * .5)
    setcoords(body, v); smooth(body, k * .6, 3)
    G["body"] = np.maximum(G["body"], np.clip(k * 1.7, 0, 1))
    v = coords(body)
    for sx in (-1, 1):
        for i in range(15 if S.get("bigmaw") else 11):
            t = lo + (hi - lo) * (i + 1) / (17 if S.get("bigmaw") else 13); w_ = wide * .95 * math.sin((t - lo) / (hi - lo) * math.pi) ** .7
            d = (np.abs(fx - sx * w_) * 1.0 + np.abs(fz - t) * 1.4 + (fy > .45) * 5 + (wh < .3) * (0 if S.get("bigmaw") else 5)); j = int(d.argmin())
            teeth_pts.append((v[j].copy(), sx, hs[0] * random.uniform(.13, .26) * (1.2 if S.get("bigmaw") else 1)))

def new_mesh(name, bm, mat, bone):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    for p in me.polygons: p.use_smooth = True
    if not me.uv_layers: me.uv_layers.new(name="UVMap")
    me.materials.append(mat); g = o.vertex_groups.new(name=bone); g.add(range(len(me.vertices)), 1, "REPLACE")
    parts.append(o); G[name] = np.zeros(len(me.vertices)); return o
def cone(bm, base, d, L, r, seg_=6, bend=None):
    d = Vector(d).normalized(); q = d.to_track_quat("Z", "Y"); prev = None; bend = Vector(bend or (0, 0, 0)); N = 4
    for i in range(N + 1):
        t = i / N; c = Vector(base) + d * L * t + bend * L * t * t; rr = r * (1 - t) ** .7
        ring = [bm.verts.new(c + q @ Vector((math.cos(a) * rr, math.sin(a) * rr, 0))) for a in [2 * math.pi * k / seg_ for k in range(seg_)]] if i < N else [bm.verts.new(c)]
        if prev:
            if len(ring) == 1: [bm.faces.new((prev[k], prev[(k + 1) % seg_], ring[0])) for k in range(seg_)]
            else: [bm.faces.new((prev[k], prev[(k + 1) % seg_], ring[(k + 1) % seg_], ring[k])) for k in range(seg_)]
        prev = ring
if teeth_pts:
    bm = bmesh.new()
    for p, sx, L in teeth_pts: cone(bm, p + np.array([0, .004, 0]), (-sx * .9, -.55, random.uniform(-.25, .25)), L, L * .17, bend=(-sx * .1, .25, 0))
    new_mesh("fangs", bm, tex_material("bone", None), "head")

if S.get("blisters"):
    v = coords(body); no = np.empty(len(v) * 3); body.data.vertices.foreach_get("normal", no); no = no.reshape(-1, 3)
    tw = sum(W["body"][:, bones.index(b)] for b in ("spine_01", "spine_02", "spine_03", "pelvis")); cand = np.where(tw > .8)[0]
    for _ in range(S["blisters"]):
        c = v[random.choice(list(cand))]; r = random.uniform(.02, .06); d = np.linalg.norm(v - c, axis=1); k = np.sqrt(np.clip(1 - (d / r) ** 2, 0, 1))
        v = v + no * (k * r * .7)[:, None]; G["body"] = np.maximum(G["body"], k * .45)
    setcoords(body, v)

if S.get("sacs"):   # severable back growths, separate mesh
    v = coords(body); bm = bmesh.new()
    for i in range(9):
        z = headB["spine_01"][2] + (headB["neck_01"][2] - headB["spine_01"][2]) * random.uniform(.15, 1.0); x = random.uniform(-.12, .12)
        d = np.abs(v[:, 0] - x) + np.abs(v[:, 2] - z) - v[:, 1] * .8; p = v[int(np.where((W["body"][:, bones.index("spine_02")] + W["body"][:, bones.index("spine_03")]) > .3, d, 99).argmin())]
        r = random.uniform(.05, .1); geo = bmesh.ops.create_icosphere(bm, subdivisions=3, radius=r)["verts"]
        for q in geo:
            n = q.co.normalized(); q.co = q.co * (1 + .25 * noise.noise(n * 2.5 + Vector((i, 0, 0)))) ; q.co.z *= 1.25; q.co += Vector(p) + Vector((0, r * .4, 0))
    o = new_mesh("sacs", bm, tex_material("sac", None), "spine_03"); G["sacs"][:] = .5

if S.get("cutlegs"):
    v = coords(body); ix = [bones.index(b) for b in bones if b.startswith(("calf", "foot", "ball"))]
    for o in list(parts):
        lw = W[o.name][:, ix].sum(1) if o.name in W else None
        if lw is None: continue
        bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[bm.verts[i] for i in np.where(lw > .55)[0]], context="VERTS")
        be = [e for e in bm.edges if e.is_boundary and o is body and e.verts[0].co.z < headB["thigh_l"][2]]
        keep = np.where(lw <= .55)[0]; W[o.name] = W[o.name][keep]; G[o.name] = G[o.name][keep]
        bm.to_mesh(o.data); bm.free()
    v = coords(body); it = [bones.index("thigh_l"), bones.index("thigh_r"), bones.index("calf_l"), bones.index("calf_r")]
    G["body"] = np.maximum(G["body"], np.clip((headB["calf_l"][2] + .14 - v[:, 2]) * 9, 0, 1) * (W["body"][:, it].sum(1) > .4))

if S.get("onehand"):
    v = coords(body); ix = [i for i, b in enumerate(bones) if b.endswith("_l") and b.split("_")[0] in ("hand", "index", "middle", "ring", "pinky", "thumb")]
    lw = W["body"][:, ix].sum(1); c = headB["hand_l"]; v = v + ((c - v) * .97) * np.clip(lw * 2 - .3, 0, 1)[:, None]; setcoords(body, v)

if S.get("gown"):   # hospital gown: cloth offset from the torso, torn at the hem
    zlo, zhi = S["gown"]; bm = bmesh.new(); bm.from_mesh(body.data); bm.normal_update(); bm.verts.ensure_lookup_table()
    ok = [i for i, b in enumerate(bones) if b.startswith(("spine", "pelvis", "thigh", "clavicle", "upperarm", "neck"))]; tw = W["body"][:, ok].sum(1)
    ia = [i for i, b in enumerate(bones) if b.startswith("upperarm")]; aw = W["body"][:, ia].sum(1)
    H = headB["neck_01"][2]; lo = zlo * headB["pelvis"][2]
    if S.get("cutlegs"): lo = headB["calf_l"][2] + .05
    dl = [vv for vv in bm.verts if tw[vv.index] < .6 or vv.co.z < lo + .11 * noise.noise(Vector((vv.co.x * 9, vv.co.y * 9, 3))) or vv.co.z > H - .02 or aw[vv.index] > .93]
    W["gown"] = np.delete(W["body"], [vv.index for vv in dl], 0)
    bmesh.ops.delete(bm, geom=dl, context="VERTS"); bm.verts.ensure_lookup_table(); bm.normal_update()
    ph = headB["pelvis"][2]; nn = [vv.normal.copy() for vv in bm.verts]
    for vv, n in zip(bm.verts, nn):
        hang = max(0, ph + .1 - vv.co.z); f = noise.fractal(Vector((vv.co.x * 7, vv.co.y * 7, vv.co.z * 2.2)), 1, 2, 4)
        vv.co += n * (.016 + .012 * f + hang * .06); vv.co.x *= 1 + hang * .25; vv.co.y = vv.co.y * (1 + hang * .3) + .02 * hang * math.sin(math.atan2(vv.co.y, vv.co.x) * 11)
    me = bpy.data.meshes.new("gown"); bm.to_mesh(me); bm.free(); g = bpy.data.objects.new("gown", me); bpy.context.collection.objects.link(g)
    me.materials.clear(); me.materials.append(tex_material("gown", None))
    for p in me.polygons: p.use_smooth = True; p.material_index = 0
    for b in bones: g.vertex_groups.get(b) or g.vertex_groups.new(name=b)
    parts.append(g); G["gown"] = np.zeros(len(me.vertices)); smooth(g, np.ones(len(me.vertices)), 2)

if S.get("arms"):   # extra pairs of arms, sharing the arm bones, offset and phase-shifted by the shoulders
    ix = [i for i, b in enumerate(bones) if b.split("_")[0] in ("upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb")]; lw = W["full"][:, ix].sum(1)
    full.data.materials.clear(); full.data.materials.append(body.data.materials[0]); [setattr(p, "material_index", 0) for p in full.data.polygons]
    armb = [bones[i] for i in ix]; ALIAS = {}
    for n in range(S["arms"]):
        def T(s, n=n):
            piv = Vector(headB["upperarm_l" if s > 0 else "upperarm_r"])
            R = Matrix.Rotation(s * math.radians((-30, 34)[n % 2]), 4, "Y") @ Matrix.Rotation(math.radians((28, -22)[n % 2]) * s, 4, "Z")
            return Matrix.Translation(piv + Vector((-s * .03, .06 + .03 * n, -.12 - .13 * n))) @ R @ Matrix.Scale((.95, .85)[n % 2], 4) @ Matrix.Translation(-piv)
        bm = bmesh.new(); bm.from_mesh(full.data); bm.verts.ensure_lookup_table(); dead = np.where(lw < .5)[0]; keep = np.where(lw >= .5)[0]
        bmesh.ops.delete(bm, geom=[bm.verts[i] for i in dead], context="VERTS")
        for vv in bm.verts: vv.co = T(1 if vv.co.x > 0 else -1) @ vv.co
        name = f"arms{n}"; me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
        me.materials.append(body.data.materials[0])
        bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode="EDIT"); eb = rig.data.edit_bones
        for b in armb:
            t = T(1 if b.endswith("_l") else -1); e = eb.new(f"{b}__{n}"); src = eb[b]; m = (t @ src.matrix).normalized(); L = src.length
            e.head = t @ src.head; e.tail = t @ src.tail; e.align_roll(m.to_3x3() @ Vector((0, 0, 1))); e.use_deform = True
            e.parent = eb[f"{par[b]}__{n}"] if par[b] in armb else eb[par[b]]; ALIAS[e.name] = (b, n)
        bpy.ops.object.mode_set(mode="OBJECT")
        parts.append(o); W[name] = W["full"][keep]; G[name] = np.full(len(keep), .15)
    parts.remove(full); bpy.data.objects.remove(full, do_unlink=True)

if S.get("crown"):  # pens, nibs and splints driven through the skull
    v = coords(body); bm = bmesh.new(); cx, cy = (hmin[0] + hmax[0]) / 2, (hmin[1] + hmax[1]) / 2
    for i in range(34):
        a = 2 * math.pi * i / 34 + random.uniform(-.1, .1); up = random.uniform(.35, 1.3); d = Vector((math.cos(a), math.sin(a), up)).normalized()
        base = Vector((cx, cy, hmin[2] + hs[2] * .72)) + Vector((d.x * hs[0] * .46, d.y * hs[1] * .46, d.z * hs[2] * .2))
        cone(bm, base, d, hs[2] * random.uniform(.5, 1.35), hs[2] * .024, 6)
    new_mesh("crown", bm, tex_material("iron", None), "head")

# ------------------------------------------------------------------ write weights, colours, uvs, normalise scale
sc = S.get("scale", 1.0)
for o in parts:
    n = len(o.data.vertices)
    if o.name in W and o.name not in ("body",) or o.name == "body":
        if o.name in W:
            o.vertex_groups.clear(); w = W[o.name]; top = np.argsort(-w, 1)[:, :4]
            suf = "__" + o.name[4:] if o.name.startswith("arms") else ""
            gs = [o.vertex_groups.new(name=b + suf if b + suf in rig.data.bones else b) for b in bones]
            for i in range(n):
                for j in top[i]:
                    if w[i, j] > .004: gs[j].add((i,), float(w[i, j]), "REPLACE")
    a = mask_layer(o); g = np.clip(G[o.name], 0, 1); col = np.zeros((n, 4)); col[:, 0] = g; col[:, 3] = 1; a.data.foreach_set("color", col.ravel())
    for p in o.data.polygons: p.use_smooth = True
    m_ = o.modifiers.new("arm", "ARMATURE"); m_.object = rig; o.parent = rig
if sc != 1:
    for o in parts: o.data.transform(Matrix.Scale(sc, 4))
    rig.data.transform(Matrix.Scale(sc, 4))

# ------------------------------------------------------------------ animation transfer
tb = {b.name: b.matrix_local.copy() for b in rig.data.bones}
def joint_dir(heads, child, b): return (Vector(heads[child]) - Vector(heads[b]))
def retarget(clip, name, first):
    before = set(bpy.data.objects); acts = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=f"{CLIPS}/{clip}.glb")
    new = [o for o in bpy.data.objects if o not in before]; src = [o for o in new if o.type == "ARMATURE"][0]
    act = src.animation_data.action if src.animation_data and src.animation_data.action else [a for a in bpy.data.actions if a not in acts][0]
    src.animation_data_create(); src.animation_data.action = act
    if hasattr(act, "slots") and act.slots and not src.animation_data.action_slot: src.animation_data.action_slot = act.slots[0]
    f0, f1 = map(int, act.frame_range); step = 1 if f1 - f0 < 50 else 2; frames = list(range(f0, f1 + 1, step))
    sr = {b.name: b.matrix_local.copy() for b in src.data.bones}; sh = {k: m.translation for k, m in sr.items()}; th_ = {k: m.translation for k, m in tb.items()}
    common = [b for b in bones if b in sr]
    align = {}
    for b in common:
        c = main_child.get(b)
        if c and c in sr:
            align[b] = joint_dir(th_, c, b).normalized().rotation_difference(joint_dir(sh, c, b).normalized())
        else: align[b] = align.get(par[b], Quaternion())
    for b in ("root", "pelvis", "spine_01", "spine_02", "spine_03", "foot_l", "foot_r", "ball_l", "ball_r", "clavicle_l", "clavicle_r", "head"): align[b] = Quaternion()
    leg = th_["pelvis"].z / sh["pelvis"].z if not S.get("cutlegs") else 1.0
    rot = {b: [] for b in bones}; loc = []
    for f in frames:
        bpy.context.scene.frame_set(f); gl = {}
        for b in bones:
            if b in sr:
                D = (src.matrix_world @ src.pose.bones[b].matrix).to_quaternion() @ (src.matrix_world @ sr[b]).to_quaternion().inverted()
                g = D @ align[b] @ tb[b].to_quaternion()
            else: g = (gl[par[b]] @ (tb[par[b]].to_quaternion().inverted() @ tb[b].to_quaternion())) if par[b] else tb[b].to_quaternion()
            gl[b] = g; p = par[b]
            restl = (tb[p].to_quaternion().inverted() @ tb[b].to_quaternion()) if p else tb[b].to_quaternion()
            posel = (gl[p].inverted() @ g) if p else g
            rot[b].append(restl.inverted() @ posel)
        dp = (src.pose.bones["pelvis"].matrix.translation - sh["pelvis"]) * leg
        if name in ("walk", "run", "crawl"): dp.x *= .5; dp.y = 0
        if S.get("cutlegs"): dp.z = min(dp.z, 0) * .6
        loc.append(tb["pelvis"].to_quaternion().inverted() @ dp)
    a = bpy.data.actions.new(name); rig.animation_data_create(); rig.animation_data.action = a
    n = len(frames); t = np.arange(n) * step
    def curve(path, i, vals, grp):
        fc = a.fcurves.new(path, index=i, action_group=grp); fc.keyframe_points.add(n); co = np.empty(n * 2); co[0::2] = t; co[1::2] = vals
        fc.keyframe_points.foreach_set("co", co); fc.keyframe_points.foreach_set("interpolation", np.ones(n, int)); fc.update()
    for b in bones:
        rig.pose.bones[b].rotation_mode = "QUATERNION"; q = rot[b]
        for i in range(1, n):
            if q[i].dot(q[i - 1]) < 0: q[i].negate()
        for i in range(4): curve(f'pose.bones["{b}"].rotation_quaternion', i, [x[i] for x in q], b)
    for e, (b, k) in (ALIAS.items() if S.get("arms") else ()):
        rig.pose.bones[e].rotation_mode = "QUATERNION"; sh_ = (k + 1) * max(1, n // 9)
        q = [rot[b][(j - sh_) % n if name in ("idle", "walk", "run") else max(0, j - sh_)] for j in range(n)]
        for i in range(4): curve(f'pose.bones["{e}"].rotation_quaternion', i, [x[i] for x in q], e)
    for i in range(3): curve('pose.bones["pelvis"].location', i, [x[i] for x in loc], "pelvis")
    a.use_fake_user = True
    for o in new: bpy.data.objects.remove(o, do_unlink=True)
    if act.name in bpy.data.actions: bpy.data.actions.remove(act)
    return a
acts = []
for i, kv in enumerate(S["clips"].split()):
    k, c = kv.split("=")
    if not os.path.exists(f"{CLIPS}/{c}.glb"): log("MISSING", c); continue
    acts.append(retarget(c, k, i == 0))
log("clips", len(acts))
rig.animation_data.action = None
for a in acts:
    tr = rig.animation_data.nla_tracks.new(); tr.name = a.name; st = tr.strips.new(a.name, 0, a); tr.mute = True
    if hasattr(a, "slots") and a.slots: st.action_slot = a.slots[0]
for pb in rig.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0)

if RENDER:
    sc_ = bpy.context.scene; sc_.render.engine = "CYCLES"; sc_.cycles.samples = 12; sc_.cycles.use_denoising = False; sc_.render.resolution_x = 900; sc_.render.resolution_y = 620
    for o in parts:   # show gore mask in the preview
        for mt in o.data.materials:
            nt = mt.node_tree; b = nt.nodes["Principled BSDF"]
            vc = nt.nodes.new("ShaderNodeVertexColor"); vc.layer_name = "Col"; mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"
            l = b.inputs["Base Color"].links; s_ = l[0].from_socket if l else None
            if s_: nt.links.new(s_, mx.inputs[6])
            else: mx.inputs[6].default_value = (.5, .46, .38, 1)
            mx.inputs[7].default_value = (.22, .01, .01, 1); nt.links.new(vc.outputs["Color"], mx.inputs[0]); nt.links.new(mx.outputs[2], b.inputs["Base Color"])
    H = max(coords(o)[:, 2].max() for o in parts)
    def light(p, e, s):
        l = bpy.data.lights.new("l", "AREA"); l.energy = e; l.size = s; o = bpy.data.objects.new("l", l); bpy.context.collection.objects.link(o); o.location = p; o.rotation_euler = (Vector((0, 0, H * .6)) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
    light((-2 * H, -2 * H, 2 * H), 160 * H * H, 1); light((2 * H, 1.5 * H, 1.5 * H), 120 * H * H, 1)
    cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); bpy.context.collection.objects.link(co); sc_.camera = co; cam.lens = 50
    for i, (act, fr, ox) in enumerate([(acts[0], 5, 0), (acts[min(3, len(acts) - 1)], 14, 0)]):
        rig.animation_data.action = act
        if hasattr(act, "slots") and act.slots: rig.animation_data.action_slot = act.slots[0]
        sc_.frame_set(fr); co.location = (.9 * H, -2.3 * H, H * .72); co.rotation_euler = (Vector((0, 0, H * .5)) - co.location).to_track_quat("-Z", "Y").to_euler()
        sc_.render.filepath = RENDER.replace(".png", f"_{i}.png"); sc_.render.resolution_x = 460; bpy.ops.render.render(write_still=True)
else:
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, NAME + ".glb"), export_format="GLB", export_animation_mode="NLA_TRACKS", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
        export_image_format="JPEG", export_jpeg_quality=88, export_optimize_animation_size=True, export_def_bones=False, export_skins=True, export_morph=False)
    log("exported", os.path.getsize(os.path.join(OUT, NAME + ".glb")) // 1024, "KB")
