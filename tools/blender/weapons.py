"""Period weapons and first-person hands. Barrel along +Y, up +Z, metres, origin at the firing-hand grip.
usage: blender -b --python weapons.py -- all | <name> [--render out.png]"""
import bpy, bmesh, sys, os, math
import numpy as np
from mathutils import Vector, Matrix, Quaternion, noise
A = sys.argv[sys.argv.index("--")+1:]; R = A[A.index("--render")+1] if "--render" in A else None
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "../../game/assets/weapons"); os.makedirs(OUT, exist_ok=True)
COL = dict(steel=(.09,.09,.1,1,.35), bluing=(.03,.035,.05,1,.28), brass=(.55,.36,.12,1,.3), copper=(.6,.25,.13,1,.32), wood=(.16,.07,.03,0,.45), leather=(.09,.05,.03,0,.6), cloth=(.035,.035,.04,0,.95), glass=(.6,.8,.9,0,.05), rubber=(.02,.02,.02,0,.7), glow=(.4,.8,1,0,.3), bone=(.6,.52,.4,0,.5), ivory=(.7,.62,.48,0,.35))
def mat(n):
    m = bpy.data.materials.get(n)
    if m: return m
    m = bpy.data.materials.new(n); m.use_nodes = True; c = COL[n]; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*c[:3], 1); b.inputs["Metallic"].default_value = c[3]; b.inputs["Roughness"].default_value = c[4]
    if n == "glow": b.inputs["Emission Color"].default_value = (.4, .8, 1, 1); b.inputs["Emission Strength"].default_value = 3
    return m
class W:
    def __init__(s): bpy.ops.wm.read_factory_settings(use_empty=True); s.g = {}
    def add(s, bm, m, part="body", bevel=.0012, sm=True):
        me = bpy.data.meshes.new("x"); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("x", me); bpy.context.collection.objects.link(o); me.materials.append(mat(m))
        if bevel:
            b = o.modifiers.new("b", "BEVEL"); b.width = bevel; b.segments = 2; b.limit_method = "ANGLE"; b.angle_limit = math.radians(38); b.harden_normals = False
        for p in me.polygons: p.use_smooth = True
        e = o.modifiers.new("e", "EDGE_SPLIT"); e.split_angle = math.radians(42)
        s.g.setdefault(part, []).append(o); return o
    def lathe(s, prof, m, o=(0,0,0), ax="Y", seg=28, part="body", bevel=0):
        """prof: list of (distance along axis, radius)"""
        bm = bmesh.new(); prev = None; q = {"Y": Matrix.Identity(3), "Z": Matrix.Rotation(math.pi/2, 3, "X"), "X": Matrix.Rotation(-math.pi/2, 3, "Z")}[ax]
        for d, r in prof:
            ring = [bm.verts.new(q @ Vector((math.cos(a)*r, d, math.sin(a)*r)) + Vector(o)) for a in [2*math.pi*i/seg for i in range(seg)]]
            if prev: [bm.faces.new((prev[i], prev[(i+1)%seg], ring[(i+1)%seg], ring[i])) for i in range(seg)]
            else: bm.faces.new(ring)
            prev = ring
        bm.faces.new(prev); return s.add(bm, m, part, bevel)
    def box(s, size, c, m, part="body", bevel=.002, rot=None, taper=1.0):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            k = taper if v.co.y > 0 else 1; v.co = Vector((v.co.x*size[0]*k, v.co.y*size[1], v.co.z*size[2]*k))
            if rot: v.co = rot @ v.co
            v.co += Vector(c)
        return s.add(bm, m, part, bevel)
    def loft(s, secs, m, part="body", n=20, p=2.6):
        """secs: (centre, half-width x, half-height, pitch degrees); superellipse sections"""
        bm = bmesh.new(); prev = None
        for c, hx, hz, pitch in secs:
            q = Matrix.Rotation(math.radians(pitch), 3, "X"); ring = []
            for i in range(n):
                a = 2*math.pi*i/n; x = math.copysign(abs(math.cos(a))**(2/p), math.cos(a))*hx; z = math.copysign(abs(math.sin(a))**(2/p), math.sin(a))*hz; ring.append(bm.verts.new(q @ Vector((x, 0, z)) + Vector(c)))
            if prev: [bm.faces.new((prev[i], prev[(i+1)%n], ring[(i+1)%n], ring[i])) for i in range(n)]
            else: bm.faces.new(ring)
            prev = ring
        bm.faces.new(prev); return s.add(bm, m, part, 0)
    def tube(s, pts, r, m, part="body", seg=10):
        bm = bmesh.new(); prev = None; pts = [Vector(p) for p in pts]
        for i, p in enumerate(pts):
            d = (pts[min(i+1, len(pts)-1)]-pts[max(i-1, 0)]).normalized(); q = d.to_track_quat("Y", "Z"); ring = [bm.verts.new(p + q @ Vector((math.cos(a)*r, 0, math.sin(a)*r))) for a in [2*math.pi*k/seg for k in range(seg)]]
            if prev: [bm.faces.new((prev[k], prev[(k+1)%seg], ring[(k+1)%seg], ring[k])) for k in range(seg)]
            prev = ring
        return s.add(bm, m, part, 0)
    def guard(s, y=.055, z=-.012, l=.03): s.tube([(0, y+l*math.cos(a)*1.1, z-.012+l*.8*math.sin(a)) for a in np.linspace(math.pi, 2*math.pi, 14)], .0028, "steel")
    def trigger(s, y=.058, z=-.008): s.tube([(0, y, z+.008), (0, y+.004, z-.005), (0, y, z-.018)], .0026, "steel", "trigger")
    def done(s, name, piv={}):
        objs = []
        for part, L in s.g.items():
            bpy.ops.object.select_all(action="DESELECT")
            for o in L:
                bpy.context.view_layer.objects.active = o; o.select_set(True)
            bpy.ops.object.convert(target="MESH")
            bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = part
            if not o.data.uv_layers: o.data.uv_layers.new()
            c = Vector(piv.get(part, (0,0,0))); o.data.transform(Matrix.Translation(-c)); o.location = c; objs.append(o)
        if R: render(R.replace(".png", f"_{name}.png"))
        bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format="GLB", export_animations=False)
def render(path):
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = 24; s.cycles.use_denoising = False; s.render.resolution_x = 640; s.render.resolution_y = 330
    s.world = bpy.data.worlds.new("w"); s.world.use_nodes = True; s.world.node_tree.nodes["Background"].inputs[0].default_value = (.12, .13, .15, 1)
    lo = Vector((9,9,9)); hi = -lo
    for o in bpy.data.objects:
        if o.type == "MESH":
            for c in o.bound_box:
                c = o.matrix_world @ Vector(c); lo = Vector(map(min, lo, c)); hi = Vector(map(max, hi, c))
    c = (lo+hi)/2; d = max(hi.y-lo.y, (hi.z-lo.z)*1.9); L = []
    for p, e in (((-1, .3, 1), 28), ((-.6, -1, .3), 10), ((1, .6, .8), 14)):
        l = bpy.data.lights.new("l", "AREA"); l.energy = e*d*d; l.size = d*.6; o = bpy.data.objects.new("l", l); bpy.context.collection.objects.link(o); o.location = c+Vector(p)*d; o.rotation_euler = (c-o.location).to_track_quat("-Z", "Y").to_euler(); L.append(o)
    co = bpy.data.objects.new("c", bpy.data.cameras.new("c")); bpy.context.collection.objects.link(co); L.append(co); s.camera = co; co.data.lens = 60; co.location = c+Vector((-1.75, -.5, .55))*d; co.rotation_euler = (c-co.location).to_track_quat("-Z", "Y").to_euler()
    s.render.filepath = path; bpy.ops.render.render(write_still=True)
    for o in L: bpy.data.objects.remove(o)

def absolution():   # side-by-side sawn trench shotgun
    w = W()
    for x in (-.0125, .0125):
        w.lathe([(.02,.0145),(.05,.0145),(.12,.0128),(.44,.0112),(.445,.0118),(.452,.0118),(.452,.0088),(.36,.0088)], "bluing", (x,0,.022), part="barrels")
        w.lathe([(.02,.0098),(.012,.0098),(.012,.004)], "brass", (x,0,.022), part="barrels", seg=20)
        w.tube([(x,-.03,.03),(x,-.036,.047),(x,-.05,.056),(x,-.058,.053)], .0042, "steel", "hammers")
    w.box((.006,.40,.004),(0,.24,.0335),"bluing","barrels",.001); w.lathe([(0,.001),(.001,.0028),(.006,.0022)],"brass",(0,.442,.0355),"Z",12,"barrels")
    w.loft([((0,-.045,.012),.019,.022,0),((0,-.02,.014),.0225,.0265,0),((0,.018,.014),.0225,.026,0)],"steel",p=4)
    for x in (-1,1): w.lathe([(0,.0001),(.0,.016),(.0025,.014),(.003,.001)],"brass",(x*.0222,-.012,.012),"X",24) if x>0 else w.lathe([(0,.0001),(0,.014),(.0025,.016)],"brass",(-.0247,-.012,.012),"X",24)
    w.loft([((0,.03,.0),.021,.010,0),((0,.10,-.002),.023,.0165,0),((0,.19,.002),.0215,.0145,0),((0,.235,.006),.015,.008,0)],"wood","barrels",p=2.4)
    w.loft([((0,-.04,.010),.0185,.021,0),((0,-.075,-.004),.0165,.0195,18),((0,-.115,-.03),.016,.019,34),((0,-.155,-.062),.0175,.0215,40),((0,-.182,-.088),.0185,.024,42),((0,-.186,-.092),.014,.019,42)],"wood",p=2.3)
    w.lathe([(0,.0135),(.003,.0135),(.003,.01)],"brass",(0,-.19,-.096),"Y",18); w.guard(.0,-.012,.03); w.trigger(-.002); w.trigger(.012); w.tube([(0,-.03,.043),(.006,-.055,.044),(.014,-.07,.043)],.004,"steel")
    w.done("absolution",{"barrels":(0,.02,.0),"hammers":(0,-.03,.03)})
def prayerwheel():  # drum-fed blowback submachine gun with a pierced jacket
    w = W(); w.lathe([(.16,.0085),(.40,.0085),(.40,.005),(.34,.005)],"bluing",(0,0,.03))
    bm = bmesh.new(); n=36; k=30; r=.0185; V=[[bm.verts.new((math.cos(2*math.pi*(i+.5*(j%2))/n)*r,.17+j*.0068,.03+math.sin(2*math.pi*(i+.5*(j%2))/n)*r)) for i in range(n)] for j in range(k)]
    for j in range(k-1):
        for i in range(n):
            if (j%5 in (1,2,3)) and (i%6 in (1,2,3)) and 1<j<k-3: continue
            bm.faces.new((V[j][i],V[j][(i+1)%n],V[j+1][(i+1)%n],V[j+1][i]))
    o=w.add(bm,"bluing",bevel=0); o.modifiers.clear(); m=o.modifiers.new("s","SOLIDIFY"); m.thickness=.002
    w.lathe([(.367,.0195),(.376,.0195),(.376,.007)],"steel",(0,0,.03)); w.lathe([(-.12,.012),(-.115,.019),(.165,.019),(.175,.0205),(.178,.0205)],"bluing",(0,0,.03)); w.lathe([(-.128,.008),(-.122,.0145),(-.112,.0145)],"steel",(0,0,.03))
    w.tube([(.018,.06,.036),(.034,.06,.038),(.044,.06,.038)],.0042,"steel","bolt"); w.lathe([(0,.0055),(.004,.0075),(.012,.0075),(.015,.004)],"steel",(.042,.06,.038),"X",16,"bolt"); w.box((.006,.10,.012),(.0165,.07,.036),"rubber")
    w.box((.03,.05,.032),(-.028,.115,.028),"steel",bevel=.003); w.lathe([(0,.001),(.0,.042),(.004,.046),(.026,.046),(.030,.042),(.030,.012),(.036,.010),(.036,.001)],"brass",(-.092,.115,.028),"X",36,"mag",0)
    for a in range(9): w.tube([(-.0925,.115+math.cos(a*.698)*.014,.028+math.sin(a*.698)*.014),(-.0925,.115+math.cos(a*.698)*.038,.028+math.sin(a*.698)*.038)],.0018,"steel","mag",6)
    w.loft([((0,.165,.004),.019,.014,0),((0,.10,.0),.021,.019,0),((0,.03,.0),.021,.02,0),((0,-.04,.004),.02,.02,0),((0,-.09,-.004),.0165,.019,14),((0,-.14,-.028),.016,.023,16),((0,-.22,-.046),.0185,.036,8),((0,-.30,-.056),.02,.049,2),((0,-.315,-.057),.019,.047,0)],"wood",p=2.3)
    w.box((.036,.006,.096),(0,-.318,-.057),"steel",bevel=.004); w.guard(.0,-.016,.028); w.trigger(.002,-.012); w.box((.004,.004,.016),(0,.355,.056),"steel"); w.box((.018,.006,.012),(0,.08,.053),"steel")
    w.done("prayerwheel",{"mag":(-.04,.115,.028),"bolt":(0,.06,.036)})
def lancet():       # electrotherapy coil: glass discharge tube, copper windings
    w = W(); w.loft([((0,-.06,.02),.022,.026,0),((0,.02,.022),.027,.031,0),((0,.11,.022),.027,.03,0),((0,.125,.022),.02,.024,0)],"wood",p=5)
    w.loft([((0,.004,.004),.0155,.019,0),((0,-.012,-.03),.0145,.0175,65),((0,-.026,-.066),.0145,.019,70),((0,-.032,-.088),.016,.021,72)],"ivory",p=2.4)
    w.lathe([(.12,.024),(.128,.024),(.132,.016),(.14,.016)],"brass",(0,0,.024)); w.lathe([(.14,.012),(.16,.0165),(.29,.0165),(.325,.009),(.34,.009)],"glass",(0,0,.024),part="tube"); w.lathe([(.14,.0025),(.33,.0025)],"glow",(0,0,.024),seg=8,part="core")
    w.tube([(math.cos(t*2*math.pi*13)*.0205,.15+t*.13,.024+math.sin(t*2*math.pi*13)*.0205) for t in np.linspace(0,1,260)],.0016,"copper",seg=6)
    for a in (0,2.094,4.188): w.tube([(math.cos(a+.52)*.026,.13,.024+math.sin(a+.52)*.026),(math.cos(a+.52)*.026,.30,.024+math.sin(a+.52)*.026),(math.cos(a+.52)*.012,.345,.024+math.sin(a+.52)*.012),(math.cos(a+.52)*.005,.40,.024+math.sin(a+.52)*.005)],.0026,"brass",seg=8)
    w.lathe([(.295,.029),(.302,.029),(.302,.024),(.295,.024)],"brass",(0,0,.024)); w.lathe([(.395,.001),(.4,.007),(.41,.007),(.42,.001)],"brass",(0,0,.024),seg=16)
    for x in (-1,1): w.lathe([(0,.011),(.05,.011),(.052,.007),(.06,.007),(.061,.001)],"copper",(x*.014,.03,.05),"Z",20,"cells"); w.lathe([(.06,.008),(.064,.012),(.068,.008),(.072,.012),(.076,.004)],"ivory",(x*.014,.03,.05),"Z",18,"cells")
    w.tube([(.014,.03,.127),(.02,.07,.13),(.012,.12,.09),(0,.135,.048)],.0028,"rubber","cells"); w.tube([(-.014,.03,.127),(-.03,.06,.125),(-.034,.11,.07),(-.02,.13,.04)],.0028,"rubber","cells")
    w.lathe([(0,.017),(.006,.017),(.008,.015)],"brass",(-.0345,.07,.026),"X",24); w.tube([(-.036,.07,.026),(-.036,.077,.036)],.001,"steel"); w.guard(.028,0,.026); w.trigger(.03,.002)
    w.done("lancet",{"cells":(0,.03,.05)})
def censer():       # breech-loading flare mortar hung with a thurible
    w = W(); w.lathe([(.015,.026),(.05,.027),(.06,.0235),(.20,.0225),(.21,.027),(.235,.031),(.24,.031),(.238,.0205),(.06,.0205)],"brass",(0,0,.03),seg=36,part="barrel")
    for y in (.09,.13,.17): w.lathe([(y,.0238),(y+.004,.0252),(y+.008,.0238)],"steel",(0,0,.03),seg=36,part="barrel")
    w.lathe([(.012,.001),(.012,.0195),(.02,.0195)],"copper",(0,0,.03),part="shell"); w.loft([((0,-.05,.02),.013,.022,0),((0,-.02,.024),.02,.029,0),((0,.016,.026),.0225,.031,0)],"steel",p=3.5)
    w.loft([((0,-.024,.004),.0155,.02,30),((0,-.042,-.03),.0148,.0185,62),((0,-.058,-.066),.0155,.02,68),((0,-.066,-.088),.018,.023,70)],"wood",p=2.3); w.tube([(0,-.048,.036),(0,-.06,.05),(0,-.074,.055)],.005,"steel","hammer"); w.guard(.0,.002,.026); w.trigger(.002,.004)
    for i in range(9): w.tube([(math.cos(t)*.0032*(1 if i%2 else .4),.215+math.sin(t)*.0,-.004-i*.0085+math.sin(t)*.0052) for t in np.linspace(0,6.283,10)],.0011,"brass","thurible",6)
    w.lathe([(0,.002),(-.006,.012),(-.016,.0175),(-.022,.0185),(-.03,.016),(-.04,.007),(-.044,.009),(-.046,.001)],"brass",(0,.215,-.08),"Z",24,"thurible"); w.lathe([(-.0215,.019),(-.0225,.019)],"glow",(0,.215,-.08),"Z",24,"thurible")
    w.done("censer",{"barrel":(0,.02,.012),"thurible":(0,.215,.0),"shell":(0,.02,.03)})
def widow():        # long revolver
    w = W(); w.lathe([(.075,.0105),(.09,.0098),(.29,.0082),(.292,.0072),(.292,.0052),(.25,.0052)],"bluing",(0,0,.043)); w.box((.007,.20,.006),(0,.185,.054),"bluing",bevel=.001); w.lathe([(.09,.0055),(.24,.0055),(.245,.003)],"bluing",(0,0,.028),seg=16); w.box((.003,.012,.011),(0,.28,.061),"brass",bevel=.001)
    prof=[]; bm=bmesh.new(); n=72; ys=(.028,.031,.070,.0725); prev=None
    for j,y in enumerate(ys):
        ring=[]
        for i in range(n):
            a=2*math.pi*i/n; r=.0205-(.0032*max(0,math.cos(a*6))**3 if j in(1,2) else .0)-(.0015 if j in(0,3) else 0); ring.append(bm.verts.new((math.cos(a)*r,y,.034+math.sin(a)*r)))
        if prev: [bm.faces.new((prev[i],prev[(i+1)%n],ring[(i+1)%n],ring[i])) for i in range(n)]
        else: bm.faces.new(ring)
        prev=ring
    bm.faces.new(prev); w.add(bm,"steel","cylinder",0)
    for i in range(6): a=math.pi/6+i*math.pi/3; w.lathe([(.0265,.0045),(.0285,.0045)],"brass",(math.cos(a)*.013,0,.034+math.sin(a)*.013),seg=14,part="cylinder")
    w.box((.013,.075,.008),(0,.05,.0585),"steel"); w.box((.013,.075,.008),(0,.05,.0085),"steel"); w.loft([((0,-.028,.03),.0065,.024,0),((0,0,.032),.0085,.03,0),((0,.024,.034),.0085,.029,0)],"steel",p=5); w.box((.013,.012,.05),(0,.08,.034),"steel")
    w.loft([((0,-.012,.012),.0145,.018,30),((0,-.03,-.022),.0145,.0175,62),((0,-.05,-.058),.0165,.0205,66),((0,-.06,-.078),.0185,.024,68),((0,-.062,-.082),.014,.018,68)],"ivory",p=2.2); w.tube([(0,-.018,.05),(0,-.028,.066),(0,-.042,.07)],.0038,"steel","hammer"); w.guard(.022,.0,.026); w.trigger(.024,.002)
    w.done("widow",{"cylinder":(0,.05,.034),"hammer":(0,-.018,.05)})
def bonesaw():
    w = W(); bm=bmesh.new(); T=[]; n=44
    for i in range(n+1):
        t=i/n; T.append((t*.34,-.034-(.006 if i%2 else 0)))
    top=[(x,.034*(1-(x/.34)**3*.55)) for x,_ in reversed(T[::2])]; f=[bm.verts.new((-.001,y,z)) for y,z in T+top]; g=[bm.verts.new((.001,y,z)) for y,z in T+top]; bm.faces.new(f); bm.faces.new(g[::-1]); [bm.faces.new((f[i],f[(i+1)%len(f)],g[(i+1)%len(f)],g[i])) for i in range(len(f))]
    w.add(bm,"steel",bevel=0); w.box((.006,.30,.01),(0,.14,.033),"brass"); w.loft([((0,.01,0),.009,.036,0),((0,-.03,-.004),.012,.017,0),((0,-.075,-.012),.0135,.018,0),((0,-.115,-.004),.013,.022,0),((0,-.128,.004),.009,.014,0)],"wood"); w.done("bonesaw")

def hands():
    import importlib; importlib.import_module("bl_ext.user_default.mpfb")
    from bl_ext.user_default.mpfb.services.humanservice import HumanService
    from bl_ext.user_default.mpfb.services.targetservice import TargetService
    CURL = {"grip": dict(index=(18,28,14), middle=(62,78,42), ring=(66,80,44), pinky=(68,82,46), thumb=(10,24,28)), "support": dict(index=(32,40,24), middle=(36,42,26), ring=(38,46,28), pinky=(42,48,30), thumb=(-4,12,10)), "lamp": dict(index=(74,84,50), middle=(76,84,50), ring=(76,84,50), pinky=(76,84,50), thumb=(34,34,34)), "claw": dict(index=(8,16,10), middle=(4,12,8), ring=(8,16,10), pinky=(14,20,14), thumb=(-10,6,8))}
    for side, pose in (("r","grip"),("l","support"),("l","lamp"),("l","claw"),("l","grip")):
        bpy.ops.wm.read_factory_settings(use_empty=True); mac=TargetService.get_default_macro_info_dict(); mac.update(gender=.15,age=.52,muscle=.45,weight=.35,height=.55)
        body=HumanService.create_human(mask_helpers=True,macro_detail_dict=mac); rig=HumanService.add_builtin_rig(body,"game_engine")
        if body.data.shape_keys:
            body.shape_key_add(name="mix",from_mix=True); [body.shape_key_remove(k) for k in list(body.data.shape_keys.key_blocks)[:-1]]; body.shape_key_remove(body.data.shape_keys.key_blocks[0])
        for m in list(body.modifiers):
            if m.type!="MASK": body.modifiers.remove(m)
        bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(body.evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg); me.transform(body.matrix_world)
        B={b.name:(np.array(rig.matrix_world@b.head_local),np.array(rig.matrix_world@b.tail_local)) for b in rig.data.bones}; par={b.name:b.parent.name if b.parent else None for b in rig.data.bones}; gi={body.vertex_groups[b].index:b for b in B if b in body.vertex_groups}
        F=("thumb","index","middle","ring","pinky"); arm=[f"lowerarm_{side}",f"hand_{side}"]+[f"{f}_0{i}_{side}" for f in F for i in (1,2,3)]
        n=len(me.vertices); w=np.zeros((n,len(arm)))
        for v in me.vertices:
            tot=sum(g.weight for g in v.groups if g.group in gi) or 1
            for g in v.groups:
                if gi.get(g.group) in arm: w[v.index,arm.index(gi[g.group])]=g.weight/tot
        co=np.array([v.co[:] for v in me.vertices]); hd=B[f"hand_{side}"][0]; el=B[f"lowerarm_{side}"][0]
        fwd=Vector(B[f"middle_01_{side}"][0]-hd).normalized(); across=Vector(B[f"index_01_{side}"][0]-B[f"pinky_01_{side}"][0]).normalized(); s=1 if side=="r" else -1
        palm=(fwd.cross(across)*s).normalized()
        # make sure 'palm' points to the thumb-tip side of the hand
        if palm.dot(Vector(B[f"thumb_03_{side}"][0]-hd))<0: palm=-palm
        M={arm[0]:Matrix(),arm[1]:Matrix()}
        for f in F:
            for i in (1,2,3):
                b=f"{f}_0{i}_{side}"; p=par[b]; d=Vector(B[b][1]-B[b][0]).normalized(); ax=(d.cross(palm) if f!="thumb" else d.cross((palm*.6-across*.2).normalized())).normalized(); h=Vector(B[b][0])
                M[b]=M.get(p,Matrix())@Matrix.Translation(h)@Matrix.Rotation(math.radians(CURL[pose][f][i-1]),4,ax)@Matrix.Translation(-h)
        out=np.zeros_like(co); h4=np.c_[co,np.ones(n)]
        for i,b in enumerate(arm): out+=w[:,i:i+1]*(h4@np.array([list(r) for r in M[b]]).T)[:,:3]
        tot=w.sum(1); 
        # canonical frame: fingers +Y, thumb up +Z, palm towards the weapon
        up=across; X=fwd.cross(up).normalized(); up=X.cross(fwd).normalized(); Rm=np.array([X,fwd,up]); c=np.array(Vector(hd)+fwd*.075+palm*.022); out=(out-c)@Rm.T
        me.vertices.foreach_set("co",out.ravel()); bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.verts[i] for i in np.where(tot<.985)[0]],context="VERTS"); keep=np.where(tot>=.985)[0]; hw=(w[keep][:,1:]).sum(1)
        sl=bm.copy(); bm.normal_update()
        for v in bm.verts: v.co+=v.normal*(.0012+.0005*noise.noise(v.co*160)+.0011*abs(noise.noise(v.co*70)))
        g=bpy.data.meshes.new("glove"); bm.to_mesh(g); bm.free(); go=bpy.data.objects.new("glove",g); bpy.context.collection.objects.link(go); g.materials.clear(); g.materials.append(mat("leather")); [setattr(p,"material_index",0) or setattr(p,"use_smooth",True) for p in g.polygons]
        m=go.modifiers.new("s","SUBSURF"); m.levels=1
        # coat sleeve: a pleated tube around the forearm
        e=((np.array(el)-c)@Rm.T); a=((hd-c)@Rm.T); sb=bmesh.new(); prev=None; E,Aw=Vector(e),Vector(a); d=(E-Aw).normalized(); q=d.to_track_quat("Y","Z"); K=30; N=36
        for j in range(K):
            t=j/(K-1); ctr=Aw.lerp(E+d*.12,t*1.0)+d*-.004; r=.0355+.016*t+(.0035 if j<4 else 0)+(.004 if j in(0,1) else 0); ring=[]
            for i in range(N):
                an=2*math.pi*i/N; f=1+.10*noise.fractal(Vector((math.cos(an)*1.6,t*7,math.sin(an)*1.6+hash(pose)%7)),1,2,4)*(1 if j>4 else .25)+.03*math.sin(t*46+math.cos(an)*3)*(j>4); ring.append(sb.verts.new(ctr+q@Vector((math.cos(an)*r*f,0,math.sin(an)*r*f*1.05))))
            if prev: [sb.faces.new((prev[i],prev[(i+1)%N],ring[(i+1)%N],ring[i])) for i in range(N)]
            prev=ring
        g2=bpy.data.meshes.new("sleeve"); sb.to_mesh(g2); sb.free(); so=bpy.data.objects.new("sleeve",g2); bpy.context.collection.objects.link(so); g2.uv_layers.new(); g2.materials.append(mat("cloth")); [setattr(p,"use_smooth",True) for p in g2.polygons]; m=so.modifiers.new("s","SOLIDIFY"); m.thickness=.004
        for o in list(bpy.data.objects):
            if o not in (go,so): bpy.data.objects.remove(o)
        for i,x in enumerate((.0,.5,1.)): pass
        if R: render(R.replace(".png",f"_hand_{side}_{pose}.png"))
        bpy.ops.export_scene.gltf(filepath=f"{OUT}/hand_{side}_{pose}.glb",export_format="GLB",export_animations=False,export_apply=True)
F={f.__name__:f for f in (absolution,prayerwheel,lancet,censer,widow,bonesaw,hands)}
for n in (F if A[0]=="all" else A[0].split(",")): F[n]()
