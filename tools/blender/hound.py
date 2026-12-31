"""Skinless avalanche dog (Pfennig) and the wild 'Truants', modelled as muscle blobs on the CC0 fox rig.
usage: blender -b --python hound.py -- <pfennig|truant> [--render x.png]"""
import bpy, bmesh, sys, os, math, random
import numpy as np
from mathutils import Vector, Matrix, noise
A = sys.argv[sys.argv.index("--")+1:]; NAME = A[0]; RENDER = A[2] if len(A) > 2 else None
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "../../game/assets/creatures"); C = "/opt/assets/m2md/fox"
wild = NAME == "truant"; random.seed(NAME); SC = .74 if wild else .62
CL = dict(idle="idle-alert", walk="walk", trot="trot", run="run", attack="bite", bark="bark", howl="howl", leap="jump", sit="sit", sleep="sleep", hit="shake-off", death="death", sneak="sneak")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=f"{C}/skeleton.glb"); rig = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
for o in list(bpy.data.objects):
    if o != rig: bpy.data.objects.remove(o)
rig.name = "rig"; acts = []; rig.animation_data_clear(); [bpy.data.actions.remove(a) for a in list(bpy.data.actions)]
for k, c in CL.items():
    b4 = set(bpy.data.objects); ac = set(bpy.data.actions); bpy.ops.import_scene.gltf(filepath=f"{C}/animations/{c}.glb")
    for o in [o for o in bpy.data.objects if o not in b4]: bpy.data.objects.remove(o, do_unlink=True)
    n = [a for a in bpy.data.actions if a not in ac]; n[0].name = k; n[0].use_fake_user = True; acts.append(n[0])
H = {b.name: Vector(b.head_local) for b in rig.data.bones}
segs = [("hips","spine_1",.2,.185),("spine_1","spine_2",.17,.2),("spine_2","chest",.215,.235),("chest","chest_tip",.2,.11),("spine_3","spine_4",.2,.15),("spine_4","spine_5",.145,.12),("spine_5","head",.12,.125),
        ("head","nose",.135,.075),("nose","head_tip",.07,.05),("mouth","mouth_tip",.045,.032),("tail_1","tail_2",.06,.045),("tail_2","tail_3",.045,.03),("tail_3","tail_4",.03,.018),("hips","tail_1",.17,.07)]
for s in "lr":
    segs += [(f"back_leg_pelvis_{s}",f"back_leg_upper_{s}",.13,.16),(f"back_leg_upper_{s}",f"back_leg_lower_{s}",.15,.075),(f"back_leg_lower_{s}",f"back_leg_ankle_{s}",.07,.04),(f"back_leg_ankle_{s}",f"back_leg_foot_{s}",.04,.04),(f"back_leg_foot_{s}",f"back_leg_tip_{s}",.05,.035),
             (f"front_leg_shoulder_{s}",f"front_leg_upper_{s}",.12,.13),(f"front_leg_upper_{s}",f"front_leg_lower_{s}",.11,.06),(f"front_leg_lower_{s}",f"front_leg_ankle_{s}",.058,.04),(f"front_leg_ankle_{s}",f"front_leg_tip_{s}",.05,.036)]
mb = bpy.data.metaballs.new("m"); mb.resolution = .035; mb.threshold = .55; mo = bpy.data.objects.new("m", mb); bpy.context.collection.objects.link(mo)
for a, b, r0, r1 in segs:
    p, q = H[a], H[b]; n = max(3, int((q-p).length/.035))
    for i in range(n+1):
        t = i/n; e = mb.elements.new(); e.co = p.lerp(q, t); e.radius = (r0*(1-t)+r1*t)*1.42*(.86 if wild and "spine" in a else 1); e.stiffness = 3
bpy.context.view_layer.update(); me = bpy.data.meshes.new_from_object(mo.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(mo)
body = bpy.data.objects.new("body", me); bpy.context.collection.objects.link(body); bpy.context.view_layer.objects.active = body; body.select_set(True)
m = body.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = .017; bpy.ops.object.modifier_apply(modifier="r")
m = body.modifiers.new("s", "SMOOTH"); m.iterations = 6; bpy.ops.object.modifier_apply(modifier="s"); me = body.data
P = [(a, np.array(H[a]), np.array(H[b])) for a, b, *_ in segs]; v = np.empty(len(me.vertices)*3); me.vertices.foreach_get("co", v); v = v.reshape(-1, 3)
D = np.empty((len(v), len(P))); T = np.empty_like(D); 
for i, (n, p, q) in enumerate(P):
    d = q-p; t = np.clip(((v-p)@d)/(d@d), 0, 1); D[:, i] = np.linalg.norm(v-(p+t[:, None]*d), axis=1); T[:, i] = t
near = D.argmin(1); no = np.empty(len(v)*3); me.vertices.foreach_get("normal", no); no = no.reshape(-1, 3)
for i in range(len(v)):  # muscle strands running along each limb, ribs across the chest
    n, p, q = P[near[i]]; ax = Vector(q-p).normalized(); c = Vector(v[i]-p); al = c.dot(ax); pr = c-ax*al; an = math.atan2(pr.dot(ax.orthogonal().cross(ax)), pr.dot(ax.orthogonal()))
    s = .009*math.sin(an*7+noise.noise(c*3)*4)*(1-abs(T[i, near[i]]-.5)) + .006*noise.noise(Vector(v[i])*22)
    if n in ("spine_1", "spine_2") and v[i, 2] < 1.12: s += .016*math.sin(v[i, 1]*46+v[i, 2]*6)
    v[i] += no[i]*s
hz = v[:, 2]; mouth = H["mouth"]; up = H["nose"]
me.vertices.foreach_set("co", v.ravel()); me.update()
bone = {n: i for i, n in enumerate([b.name for b in rig.data.bones])}; w = 1/(D+.012)**5; w /= w.sum(1, keepdims=True)
for n, *_ in P:
    if n not in body.vertex_groups: body.vertex_groups.new(name=n)
for i in range(len(v)):
    for j in np.argsort(-w[i])[:4]:
        if w[i, j] > .01: g = body.vertex_groups[P[j][0]]; g.add((i,), float(w[i, j]), "ADD")
def mat(n):
    m = bpy.data.materials.new(n); m.use_nodes = True; return m
me.materials.append(mat("muscle")); [setattr(p, "use_smooth", True) for p in me.polygons]
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(); bpy.ops.object.mode_set(mode="OBJECT")
def cones(name, L, bone_, mt):
    bm = bmesh.new()
    for p, d, l, r in L:
        g = bmesh.ops.create_cone(bm, cap_ends=True, segments=7, radius1=r, radius2=r*.08, depth=l)["verts"]; q = Vector(d).to_track_quat("Z", "Y")
        for x in g: x.co = q @ (x.co+Vector((0, 0, l/2))) + Vector(p)
    m = bpy.data.meshes.new(name); bm.to_mesh(m); bm.free(); o = bpy.data.objects.new(name, m); bpy.context.collection.objects.link(o); m.uv_layers.new(); m.materials.append(mt)
    o.vertex_groups.new(name=bone_).add(range(len(m.vertices)), 1, "REPLACE"); [setattr(p, "use_smooth", True) for p in m.polygons]; return o
bo = mat("bone"); ps = [body]
j0, j1 = H["mouth"], H["mouth_tip"]; n0, n1 = H["nose"], H["head_tip"]
ps.append(cones("t_up", [(n0.lerp(n1, t)+Vector((x*(.075-.035*t), 0, -.03)), (x*.15, -.1, -1), random.uniform(.05, .11)*(1.4 if wild else .8), .011) for t in np.linspace(0, 1.05, 8) for x in (-1, 1)], "nose", bo))
ps.append(cones("t_lo", [(j0.lerp(j1, t)+Vector((x*.034, 0, .0)), (x*.15, -.1, 1), random.uniform(.04, .08)*(1.4 if wild else .8), .009) for t in np.linspace(0, 1, 7) for x in (-1, 1)], "mouth", bo))
ps.append(cones("spines", [(H[a].lerp(H[b], t)+Vector((0, 0, r)), (0, .5, 1), random.uniform(.04, .1)*(2.0 if wild else .7), .016) for a, b, r in (("hips","spine_1",.2),("spine_1","spine_2",.2),("spine_2","spine_4",.19)) for t in np.linspace(0, .9, 4)], "spine_2", bo))
em = mat("glow")
for x in (-1, 1): ps.append(cones(f"eye{x}", [(H["head"].lerp(H["nose"], .42)+Vector((x*.082, 0, .055)), (x, -.6, .3), .012, .02)], "head", em))
if not wild:  # rescue collar and brandy cask
    bm = bmesh.new(); c = H["spine_5"].lerp(H["spine_4"], .35); ax = (H["spine_5"]-H["spine_4"]).normalized(); q = ax.to_track_quat("Z", "Y")
    g = bmesh.ops.create_cone(bm, cap_ends=False, segments=32, radius1=.2, radius2=.185, depth=.07)["verts"]
    for x in g: x.co = q @ x.co + c
    m = bpy.data.meshes.new("collar"); bm.to_mesh(m); bm.free(); o = bpy.data.objects.new("collar", m); bpy.context.collection.objects.link(o); m.uv_layers.new(); m.materials.append(mat("leather")); o.vertex_groups.new(name="spine_5").add(range(len(m.vertices)), 1, "REPLACE"); bpy.context.view_layer.objects.active = o; sm = o.modifiers.new("s", "SOLIDIFY"); sm.thickness = .012; bpy.ops.object.modifier_apply(modifier="s"); ps.append(o)
    bm = bmesh.new(); g = bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=.06, radius2=.06, depth=.15)["verts"]
    for x in g: r = 1+.18*(1-(x.co.z/.075)**2); x.co = Matrix.Rotation(math.pi/2, 3, "Y") @ Vector((x.co.x*r, x.co.y*r, x.co.z)) + c + Vector((0, -.12, -.2))
    m = bpy.data.meshes.new("cask"); bm.to_mesh(m); bm.free(); o = bpy.data.objects.new("cask", m); bpy.context.collection.objects.link(o); m.uv_layers.new(); m.materials.append(mat("wood")); o.vertex_groups.new(name="spine_5").add(range(len(m.vertices)), 1, "REPLACE"); ps.append(o)
for o in ps:
    a = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); col = np.zeros((len(o.data.vertices), 4)); col[:, 3] = 1
    if o is body: col[:, 0] = np.clip([.55+.6*noise.noise(Vector(x)*3) for x in v], 0, 1)
    a.data.foreach_set("color", col.ravel()); o.data.color_attributes.active_color = a; o.data.transform(Matrix.Scale(SC, 4)); o.parent = rig; o.modifiers.new("a", "ARMATURE").object = rig
rig.data.transform(Matrix.Scale(SC, 4))
for a in acts:
    for fc in (a.fcurves if len(a.fcurves) else []):
        if fc.data_path.endswith("location"):
            for k in fc.keyframe_points: k.co.y *= SC; k.handle_left.y *= SC; k.handle_right.y *= SC
    rig.animation_data_create(); t = rig.animation_data.nla_tracks.new(); t.name = a.name; s = t.strips.new(a.name, 0, a); t.mute = True
    if a.slots: s.action_slot = a.slots[0]
print("## verts", len(v), [a.name for a in acts])
if RENDER:
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = 16; s.cycles.use_denoising = False; s.render.resolution_x = 700; s.render.resolution_y = 460
    me.materials[0].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.25, .03, .025, 1); me.materials[0].node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .3
    for p, e in (((-2, -2, 2.4), 120), ((2, 1.5, 1.5), 90)):
        l = bpy.data.lights.new("l", "AREA"); l.energy = e; o = bpy.data.objects.new("l", l); bpy.context.collection.objects.link(o); o.location = p; o.rotation_euler = (Vector((0, 0, .5))-Vector(p)).to_track_quat("-Z", "Y").to_euler()
    c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); bpy.context.collection.objects.link(c); s.camera = c; c.location = (1.7, -2.0, 1.0); c.rotation_euler = (Vector((0, .1, .5))-c.location).to_track_quat("-Z", "Y").to_euler()
    rig.animation_data.action = acts[3]; s.frame_set(4); s.render.filepath = RENDER; bpy.ops.render.render(write_still=True)
else:
    os.makedirs(OUT, exist_ok=True); bpy.ops.export_scene.gltf(filepath=f"{OUT}/{NAME}.glb", export_format="GLB", export_animation_mode="NLA_TRACKS", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
