# Shinobi Legends - R6 animation set authored in Blender.
# Run headless:  blender -b -P ninja_anims.py
# Builds an R6 rig (parts pivot at the real R6 Motor6D joints), keys idle / walk / run / jump / fall,
# renders progress sheets to progress/ and exports src/shared/Anims.lua for the game.
#
# Convention (same as the game): each joint value is a rotation in the PARENT part's space,
# Roblox axes, degrees: x>0 swings a limb forward, root x<0 leans forward; z>0 swings a RIGHT limb outward.
# Roblox (x right, y up, z back) maps to Blender (x, -z, y).
import bpy, math, os
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "progress")
os.makedirs(OUT, exist_ok=True)
LUA = os.path.join(HERE, "..", "src", "shared", "Anims.lua")
TAU = math.tau
FPS = 30

def ease(t):  # smooth in/out
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)

def mix(a, b, t):
    return a + (b - a) * t

# ---------------------------------------------------------------- clips: f(p) -> {joint: (x, y, z, yOffset)}
def idle(p):
    b = math.sin(TAU * p)
    return {
        "root": (0.8 * b, 0, 0, 0.035 * b),
        "neck": (-1.5 * b + 2, 1.5 * math.sin(TAU * p + 1), 0, 0),
        "rs": (1.5 * math.sin(TAU * p + 0.4), 0, 4 + 2 * b, 0),
        "ls": (1.5 * math.sin(TAU * p + 0.4), 0, -4 - 2 * b, 0),
        "rh": (0, 0, 2, 0), "lh": (0, 0, -2, 0),
    }

def walk(p):
    s, c2 = math.sin(TAU * p), math.cos(2 * TAU * p)
    leg = 34 * s + 4 * math.sin(2 * TAU * p)            # slightly longer forward reach
    return {
        "root": (-4 + 1.5 * c2, -5 * s, 2 * s, 0.07 * c2 - 0.03),
        "neck": (3 - 1.5 * c2, 4 * s, -1.5 * s, 0),
        "rs": (-28 * math.sin(TAU * p - 0.25), 0, 5, 0),
        "ls": (28 * math.sin(TAU * p - 0.25), 0, -5, 0),
        "rh": (leg, 0, 2, 0),
        "lh": (-34 * s + 4 * math.sin(2 * TAU * p), 0, -2, 0),
    }

def run(p):   # Naruto sprint: deep lean, arms trailing straight back
    s, c2 = math.sin(TAU * p), math.cos(2 * TAU * p)
    def leg(q):
        return 52 * math.sin(TAU * q) + 10 * math.sin(2 * TAU * q - 0.6)
    return {
        "root": (-30 + 3 * c2, 7 * s, 2.5 * s, -0.16 * c2 - 0.04),
        "neck": (26 - 3 * c2, -5 * s, 0, 0),
        "rs": (-72 + 4 * c2, 0, 14 + 3 * s, 0),
        "ls": (-72 + 4 * c2, 0, -14 + 3 * s, 0),
        "rh": (leg(p), 0, 3, 0),
        "lh": (leg(p + 0.5), 0, -3, 0),
    }

def jump(p):  # one-shot: crouch -> spring up into a ninja leap, holds the last frame
    a = ease(p / 0.25)            # anticipation
    b = ease((p - 0.25) / 0.75)   # launch
    return {
        "root": (mix(mix(0, -14, a), -10, b), 0, 0, mix(mix(0, -0.25, a), 0.05, b)),
        "neck": (mix(mix(0, -8, a), 14, b), 0, 0, 0),
        "rs": (mix(mix(0, -25, a), -58, b), 0, mix(4, 24, b), 0),
        "ls": (mix(mix(0, -25, a), -58, b), 0, mix(-4, -24, b), 0),
        "rh": (mix(mix(0, 22, a), 62, b), 0, 3, 0),
        "lh": (mix(mix(0, 22, a), -18, b), 0, -3, 0),
    }

def fall(p):
    s = math.sin(TAU * p)
    return {
        "root": (-6 + 1.5 * s, 0, 0, 0),
        "neck": (10 + 2 * s, 0, 0, 0),
        "rs": (-40 + 6 * s, 0, 38 + 5 * math.sin(TAU * p + 1), 0),
        "ls": (-40 + 6 * s, 0, -38 - 5 * math.sin(TAU * p + 1), 0),
        "rh": (30 + 5 * s, 0, 4, 0),
        "lh": (-12 - 5 * s, 0, -4, 0),
    }

CLIPS = {  # name: (fn, frames, loop)
    "idle": (idle, 72, True),
    "walk": (walk, 32, True),
    "run": (run, 16, True),
    "jump": (jump, 12, False),
    "fall": (fall, 24, True),
}

# ---------------------------------------------------------------- R6 rig (Roblox coords, pivots = Motor6D C0 positions)
RIG = {
    "root": (None,   (0, 3, 0),     [((0, 0, 0), (2, 2, 1), "suit"), ((0, 0.1, -0.5), (1.1, 1.2, 0.08), "zip"),
                                     ((0, -0.85, 0), (2.04, 0.3, 1.04), "belt")]),
    "neck": ("root", (0, 1, 0),     [((0, 0.5, 0), (1.2, 1.2, 1.2), "skin"), ((0, 0.72, 0), (1.27, 0.26, 1.27), "band"),
                                     ((0, 0.72, -0.64), (0.5, 0.2, 0.05), "plate"), ((0, 1.17, 0.05), (1.32, 0.34, 1.32), "hair"),
                                     ((0.25, 0.42, -0.61), (0.16, 0.24, 0.04), "eye"), ((-0.25, 0.42, -0.61), (0.16, 0.24, 0.04), "eye")]),
    "rs":   ("root", (1, 0.5, 0),   [((0.5, -0.6, 0), (1, 1.8, 1), "suit"), ((0.5, -1.65, 0), (0.92, 0.3, 0.92), "skin")]),
    "ls":   ("root", (-1, 0.5, 0),  [((-0.5, -0.6, 0), (1, 1.8, 1), "suit"), ((-0.5, -1.65, 0), (0.92, 0.3, 0.92), "skin")]),
    "rh":   ("root", (1, -1, 0),    [((-0.5, -0.85, 0), (1, 1.7, 1), "pants"), ((-0.5, -1.82, -0.08), (1.02, 0.36, 1.16), "shoe")]),
    "lh":   ("root", (-1, -1, 0),   [((0.5, -0.85, 0), (1, 1.7, 1), "pants"), ((0.5, -1.82, -0.08), (1.02, 0.36, 1.16), "shoe")]),
}
COLORS = {"suit": (0.95, 0.38, 0.05), "pants": (0.9, 0.33, 0.04), "zip": (0.06, 0.06, 0.08), "belt": (0.06, 0.08, 0.2),
          "skin": (1.0, 0.78, 0.6), "band": (0.08, 0.15, 0.45), "plate": (0.75, 0.78, 0.82), "hair": (0.98, 0.82, 0.15),
          "shoe": (0.05, 0.1, 0.3), "eye": (0.02, 0.02, 0.03)}

def rb(v):
    return Vector((v[0], -v[2], v[1]))

def rot(x, y, z):  # Roblox CFrame.Angles(x, y, z) expressed in Blender axes
    r = math.radians
    return Matrix.Rotation(r(x), 4, "X") @ Matrix.Rotation(r(y), 4, "Z") @ Matrix.Rotation(-r(z), 4, "Y")

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS

def material(name, rgb, rough=0.55):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = rough
    return m
mats = {k: material(k, c) for k, c in COLORS.items()}
ink = material("ink", (0, 0, 0), 1)
ink.use_backface_culling = True

def box(name, centre, size, mat, parent):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.active_object
    o.name = name
    o.scale = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(scale=True)
    o.location = rb(centre)
    o.parent = parent
    bev = o.modifiers.new("bevel", "BEVEL"); bev.width = 0.06; bev.segments = 3
    o.data.materials.append(mats[mat]); o.data.materials.append(ink)
    if mat != "eye":
        hull = o.modifiers.new("outline", "SOLIDIFY")   # inverted-hull black outline
        hull.thickness = 0.04; hull.offset = 1; hull.use_flip_normals = True; hull.material_offset = 1
    bpy.ops.object.shade_smooth()

joints = {}
for name, (parent, pivot, boxes) in RIG.items():
    e = bpy.data.objects.new("J_" + name, None)
    scene.collection.objects.link(e)
    e.parent = joints.get(parent)
    e.location = rb(pivot)
    e.rotation_mode = "QUATERNION"
    joints[name] = e
    for i, (c, s, m) in enumerate(boxes):
        box(f"{name}_{i}", c, s, m, e)

def apply(P):
    for name, e in joints.items():
        x, y, z, py = P[name]
        e.rotation_quaternion = rot(x, y, z).to_quaternion()
        e.location = rb(RIG[name][1]) + rb((0, py, 0))

# ---------------------------------------------------------------- bake every clip as Blender actions + data for the game
baked = {}
for cname, (fn, n, loop) in CLIPS.items():
    frames = []
    for f in range(n):
        p = f / n if loop else f / (n - 1)
        frames.append(fn(p))
    baked[cname] = (frames, loop)
    for e in joints.values():
        e.animation_data_clear()
    for f, P in enumerate(frames):
        apply(P)
        for e in joints.values():
            e.keyframe_insert("rotation_quaternion", frame=f + 1)
            e.keyframe_insert("location", frame=f + 1)
    for e in joints.values():
        if e.animation_data and e.animation_data.action:
            e.animation_data.action.name = f"{cname}_{e.name}"
            e.animation_data.action.use_fake_user = True

# ---------------------------------------------------------------- stage + renders
for e in joints.values():
    e.animation_data_clear()
bpy.ops.mesh.primitive_plane_add(size=80)
bpy.context.active_object.data.materials.append(material("ground", (0.24, 0.32, 0.22), 0.9))
world = bpy.data.worlds.new("w"); scene.world = world; world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.7, 0.92, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.6
def light(loc, energy, rgb, size):
    d = bpy.data.lights.new(str(loc), "AREA"); d.energy = energy; d.color = rgb; d.size = size
    o = bpy.data.objects.new(d.name, d); o.location = loc; scene.collection.objects.link(o)
    o.rotation_euler = (Vector((0, 0, 2.5)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
light((6, 6, 9), 900, (1, 0.95, 0.88), 6)
light((-7, 3, 5), 300, (0.75, 0.85, 1), 6)
light((0, -7, 6), 700, (1, 0.8, 0.6), 4)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scene.collection.objects.link(cam); scene.camera = cam
cam.data.lens = 50
for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
    try:
        scene.render.engine = eng; break
    except TypeError:
        pass
scene.render.resolution_x = scene.render.resolution_y = 400

def shot(path, P, loc, target=(0, 0, 2.6)):
    apply(P)
    cam.location = loc
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)

SIDE, HERO = (13, 0, 3.0), (9, 9, 4.2)
for cname, (frames, loop) in baked.items():
    n = len(frames)
    for k in range(6):
        idx = round(k * (n - 1) / 5) if not loop else (k * n) // 6
        shot(os.path.join(OUT, f"{cname}_{k}.png"), frames[idx], HERO if cname in ("jump", "fall", "idle") else SIDE)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "ninja_anims.blend"))

# ---------------------------------------------------------------- export for the game
os.makedirs(os.path.dirname(LUA), exist_ok=True)
with open(LUA, "w") as fh:
    fh.write("-- GENERATED by blender/ninja_anims.py - do not edit by hand.\n")
    fh.write("-- R6 clips. Per joint: {x, y, z degrees, y offset} in the parent part's space.\n")
    fh.write(f"return {{\n\tfps = {FPS},\n\tclips = {{\n")
    for cname, (frames, loop) in baked.items():
        fh.write(f"\t\t{cname} = {{ loop = {'true' if loop else 'false'}, frames = {{\n")
        for P in frames:
            fh.write("\t\t\t{ " + ", ".join(f"{k} = {{{v[0]:.2f}, {v[1]:.2f}, {v[2]:.2f}, {v[3]:.3f}}}" for k, v in P.items()) + " },\n")
        fh.write("\t\t} },\n")
    fh.write("\t},\n}\n")
print("DONE")
