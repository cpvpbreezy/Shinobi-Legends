# Shinobi Legends - ninja run cycle authored in Blender.
# Run headless:  blender -b -P ninja_run.py -- <out_dir>
# Builds an R15-proportioned rig (parts parented at the real R15 joint pivots), keys a
# Naruto-style sprint cycle, renders progress pictures and exports src/shared/NinjaRun.lua.
#
# Convention (same as the game): every joint value is a rotation in the PARENT part's space,
# Roblox axes, degrees: x>0 swings a limb forward, root x<0 leans the body forward.
# Roblox (x right, y up, z back) maps to Blender (x, -z, y): a +90deg turn about X.
import bpy, math, os, sys
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = argv[0] if argv else os.path.join(HERE, "progress")
os.makedirs(OUT, exist_ok=True)
LUA = os.path.join(HERE, "..", "src", "shared", "NinjaRun.lua")

FPS, FRAMES = 30, 16          # one full stride = 16 frames (0.53 s)

# ---------------------------------------------------------------- animation (keys per phase 0..1)
def leg(p):
    """one leg's hip/knee at phase p (0 = this foot reaches forward)."""
    keys = [  # phase, hip, knee
        (0.00, 72, -12),   # reach
        (0.18, 30, -28),   # contact, load under the body
        (0.45, -48, -18),  # push-off, leg extended behind
        (0.70, -10, -128), # heel kicks up to the butt
        (0.88, 55, -95),   # knee drives high and forward
        (1.00, 72, -12),
    ]
    return catmull(keys, p)

def catmull(keys, p):
    p %= 1.0
    for i in range(len(keys) - 1):
        t0, t1 = keys[i][0], keys[i + 1][0]
        if p <= t1:
            u = (p - t0) / (t1 - t0)
            prev = keys[i - 1] if i > 0 else keys[-2]
            nxt = keys[i + 2] if i + 2 < len(keys) else keys[1]
            out = []
            for k in range(1, len(keys[i])):
                a, b, c, d = prev[k], keys[i][k], keys[i + 1][k], nxt[k]
                out.append(0.5 * ((2 * b) + (-a + c) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (-a + 3 * b - 3 * c + d) * u ** 3))
            return out
    return list(keys[-1][1:])

def pose(f):
    """joint -> (x, y, z deg, y-offset studs) for frame f."""
    p = f / FRAMES
    s2 = math.sin(p * 4 * math.pi)            # twice per stride (once per step)
    s1 = math.sin(p * 2 * math.pi)            # once per stride
    rh, rk = leg(p)
    lh, lk = leg(p + 0.5)
    bob = -0.22 * math.cos(p * 4 * math.pi - 0.9) - 0.05
    P = {
        "root":  (-30 + 3 * s2, 6 * s1, 2.5 * s1, bob),
        "waist": (-8, -9 * s1, -2 * s1, 0),
        "neck":  (26 - 3 * s2, 4 * s1, 0, 0),
        # arms swept straight back, palms up, tiny sway for life
        "rs":    (-58 + 3 * s2, -8, 10 + 3 * s1, 0),
        "ls":    (-58 + 3 * s2, 8, -10 + 3 * s1, 0),
        "re":    (-6, 0, 0, 0),
        "le":    (-6, 0, 0, 0),
        "rh":    (rh, 0, 3, 0),
        "lh":    (lh, 0, -3, 0),
        "rk":    (rk, 0, 0, 0),
        "lk":    (lk, 0, 0, 0),
    }
    return P

# ---------------------------------------------------------------- rig (R15 proportions, Roblox coords)
# name: (parent, pivot in parent space, [(box centre rel. pivot, size, material)])
RIG = {
    "root":  (None,    (0, 3.2, 0),     [((0, -0.2, 0), (2.0, 0.4, 1.0), "pants")]),
    "waist": ("root",  (0, 0.0, 0),     [((0, 0.8, 0), (2.0, 1.6, 1.0), "suit"), ((0, 0.55, -0.45), (1.2, 0.9, 0.12), "zip")]),
    "neck":  ("waist", (0, 1.6, 0),     [((0, 0.62, 0), (1.25, 1.25, 1.25), "skin"), ((0, 0.86, 0), (1.32, 0.3, 1.32), "band"),
                                          ((0, 0.86, -0.67), (0.55, 0.24, 0.05), "plate"), ((0, 1.32, 0.05), (1.35, 0.32, 1.35), "hair")]),
    "rs":    ("waist", (1.5, 1.45, 0),  [((0, -0.55, 0), (0.95, 1.1, 0.95), "suit")]),
    "re":    ("rs",    (0, -1.1, 0),    [((0, -0.45, 0), (0.9, 0.9, 0.9), "suit"), ((0, -1.05, 0), (0.8, 0.35, 0.8), "skin")]),
    "ls":    ("waist", (-1.5, 1.45, 0), [((0, -0.55, 0), (0.95, 1.1, 0.95), "suit")]),
    "le":    ("ls",    (0, -1.1, 0),    [((0, -0.45, 0), (0.9, 0.9, 0.9), "suit"), ((0, -1.05, 0), (0.8, 0.35, 0.8), "skin")]),
    "rh":    ("root",  (0.5, -0.4, 0),  [((0, -0.7, 0), (0.98, 1.4, 0.98), "pants")]),
    "rk":    ("rh",    (0, -1.4, 0),    [((0, -0.62, 0), (0.92, 1.24, 0.92), "pants"), ((0, -1.3, -0.12), (0.95, 0.32, 1.2), "shoe")]),
    "lh":    ("root",  (-0.5, -0.4, 0), [((0, -0.7, 0), (0.98, 1.4, 0.98), "pants")]),
    "lk":    ("lh",    (0, -1.4, 0),    [((0, -0.62, 0), (0.92, 1.24, 0.92), "pants"), ((0, -1.3, -0.12), (0.95, 0.32, 1.2), "shoe")]),
}
COLORS = {"suit": (0.95, 0.38, 0.05), "pants": (0.9, 0.33, 0.04), "zip": (0.06, 0.06, 0.08), "skin": (1.0, 0.78, 0.6),
          "band": (0.08, 0.15, 0.45), "plate": (0.75, 0.78, 0.82), "hair": (0.98, 0.82, 0.15), "shoe": (0.05, 0.1, 0.3)}

def rb(v):  # Roblox vector -> Blender
    return Vector((v[0], -v[2], v[1]))

def rot(x, y, z):  # Roblox CFrame.Angles(x,y,z) in Blender axes
    r = math.radians
    return Matrix.Rotation(r(x), 4, "X") @ Matrix.Rotation(r(y), 4, "Z") @ Matrix.Rotation(-r(z), 4, "Y")

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS

mats = {}
def material(name, rgb):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = 0.55
    return m
for k, c in COLORS.items():
    mats[k] = material(k, c)
ink = bpy.data.materials.new("ink")
ink.use_nodes = True
ink.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0, 0, 0, 1)
ink.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
ink.use_backface_culling = True

def box(name, centre, size, mat, parent):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.active_object
    o.name = name
    o.scale = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(scale=True)
    o.location = rb(centre)
    o.parent = parent
    bev = o.modifiers.new("bevel", "BEVEL"); bev.width = 0.07; bev.segments = 3
    o.data.materials.append(mats[mat])
    o.data.materials.append(ink)
    hull = o.modifiers.new("outline", "SOLIDIFY")   # inverted-hull black outline, like in game
    hull.thickness = 0.045; hull.offset = 1; hull.use_flip_normals = True; hull.material_offset = 1
    bpy.ops.object.shade_smooth()
    return o

joints = {}
for name, (parent, pivot, boxes) in RIG.items():
    e = bpy.data.objects.new("J_" + name, None)
    scene.collection.objects.link(e)
    e.empty_display_size = 0.2
    e.parent = joints.get(parent)
    e.location = rb(pivot)
    e.rotation_mode = "QUATERNION"
    joints[name] = e
    for i, (c, s, m) in enumerate(boxes):
        box(f"{name}_{i}", c, s, m, e)

# ---------------------------------------------------------------- bake keys
baked = []
for f in range(FRAMES + 1):
    P = pose(f % FRAMES)
    baked.append(P)
    for name, e in joints.items():
        x, y, z, py = P[name]
        e.rotation_quaternion = rot(x, y, z).to_quaternion()
        e.location = rb(RIG[name][1]) + rb((0, py, 0))
        e.keyframe_insert("rotation_quaternion", frame=f + 1)
        e.keyframe_insert("location", frame=f + 1)
scene.frame_start, scene.frame_end = 1, FRAMES

# ---------------------------------------------------------------- stage, lights, camera
bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0))
ground = bpy.context.active_object
ground.data.materials.append(material("ground", (0.22, 0.3, 0.2)))
world = bpy.data.worlds.new("w"); scene.world = world; world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.7, 0.9, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.6
def light(kind, loc, energy, rgb=(1, 1, 1), size=3):
    d = bpy.data.lights.new(kind + str(loc), kind); d.energy = energy; d.color = rgb
    if kind == "AREA": d.size = size
    o = bpy.data.objects.new(d.name, d); o.location = loc; scene.collection.objects.link(o)
    o.rotation_euler = (Vector((0, 0, 2.6)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
light("AREA", (6, 6, 9), 900, (1, 0.95, 0.88), 6)      # key
light("AREA", (-7, 3, 5), 300, (0.75, 0.85, 1), 6)     # fill
light("AREA", (0, -7, 6), 700, (1, 0.8, 0.6), 4)       # rim
cam_d = bpy.data.cameras.new("cam"); cam_d.lens = 50
cam = bpy.data.objects.new("cam", cam_d); scene.collection.objects.link(cam); scene.camera = cam
def aim(loc, target=(0, 0, 2.7)):
    cam.location = loc
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()

for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
    try:
        scene.render.engine = eng; break
    except TypeError:
        pass
scene.render.resolution_x = scene.render.resolution_y = 720
scene.view_settings.view_transform = "AgX" if "AgX" in [i.identifier for i in scene.view_settings.bl_rna.properties["view_transform"].enum_items] else "Filmic"

def render(path, frame, cam_loc):
    scene.frame_set(frame); aim(cam_loc)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)

side, three_q = (15, 0, 3.2), (11, 10, 4.5)
for f in range(1, FRAMES + 1, 2):                         # 8 frames, side view: filmstrip
    render(os.path.join(OUT, f"side_{f:02d}.png"), f, side)
render(os.path.join(OUT, "hero_reach.png"), 1, three_q)
render(os.path.join(OUT, "hero_tuck.png"), 6, (-9, 12, 4))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "ninja_run.blend"))

# ---------------------------------------------------------------- export to the game
os.makedirs(os.path.dirname(LUA), exist_ok=True)
with open(LUA, "w") as fh:
    fh.write("-- GENERATED by blender/ninja_run.py - do not edit by hand.\n")
    fh.write(f"-- Ninja run cycle: {FRAMES} frames at {FPS} fps. Per joint: {{x, y, z degrees, y offset}} in parent space.\n")
    fh.write(f"return {{\n\tfps = {FPS},\n\tframes = {{\n")
    for P in baked[:FRAMES]:
        parts = ", ".join(f"{k} = {{{v[0]:.2f}, {v[1]:.2f}, {v[2]:.2f}, {v[3]:.3f}}}" for k, v in P.items())
        fh.write(f"\t\t{{ {parts} }},\n")
    fh.write("\t},\n}\n")
print("DONE ->", OUT, LUA)
