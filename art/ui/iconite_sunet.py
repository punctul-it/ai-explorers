# Iconițele butonului de sunet din meniu (StarterGui.Meniu.Butoane.Sunet): un difuzor cu
# două unde („Sunet”, totul pornit), difuzorul cu o singură undă („FaraMuzica”, efectele
# merg, muzica nu) și difuzorul cu un X („FaraSunet”). Butonul trece prin cele trei stări
# (vezi game/src/StarterPlayerScripts/UI/SunetMeniu.lua).
# Modelate ca celelalte iconițe din Iconite.blend (colecții Ic_<Nume>, materialele Ic_Alb,
# Ic_Bleumarin, Ic_Cyan), randate în iconite/<Nume>.png; fișierul .blend se salvează.
#
# Folosire (fără interfață):
#   blender -b art/ui/Iconite.blend --python art/ui/iconite_sunet.py
# Colecțiile vechi cu aceleași nume sunt șterse și refăcute.

import math
import os

import bmesh
import bpy
import mathutils

SCENA = "Iconite"
DIRECTIE = mathutils.Vector((5.2, -8.5, 5.0)).normalized()  # ca în randeaza_iconite.py
UMPLERE = 0.92
NUME = ["Sunet", "FaraMuzica", "FaraSunet"]

sc = bpy.data.scenes[SCENA]
cam = sc.camera
dosar = os.path.join(os.path.dirname(bpy.data.filepath), "iconite")

ALB = bpy.data.materials["Ic_Alb"]
BLEUMARIN = bpy.data.materials["Ic_Bleumarin"]
CYAN = bpy.data.materials["Ic_Cyan"]

SPRE_CAMERA = math.atan2(DIRECTIE.x, -DIRECTIE.y)


def colectie_noua(nume):
    vechi = bpy.data.collections.get("Ic_" + nume)
    if vechi:
        for o in list(vechi.objects):
            bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.collections.remove(vechi)
    c = bpy.data.collections.new("Ic_" + nume)
    sc.collection.children.link(c)
    return c


def obiect(nume, mesh, colectie, material, rotunjire=0.0):
    o = bpy.data.objects.new(nume, mesh)
    colectie.objects.link(o)
    o.data.materials.append(material)
    for f in o.data.polygons:
        f.use_smooth = True
    if rotunjire > 0:
        m = o.modifiers.new("Rotunjire", "BEVEL")
        m.width = rotunjire
        m.segments = 6
        m.limit_method = "NONE"
    return o


def cutie(nume, colectie, material, marime, loc, rot=(0, 0, 0), rotunjire=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=marime, verts=bm.verts)
    me = bpy.data.meshes.new(nume)
    bm.to_mesh(me)
    bm.free()
    o = obiect(nume, me, colectie, material, rotunjire)
    o.location = loc
    o.rotation_euler = rot
    return o


def con(nume, colectie, material, raza1, raza2, lungime, loc, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=40, radius1=raza1, radius2=raza2, depth=lungime)
    me = bpy.data.meshes.new(nume)
    bm.to_mesh(me)
    bm.free()
    o = obiect(nume, me, colectie, material)
    o.location = loc
    o.rotation_euler = rot
    return o


def arc(nume, colectie, material, raza, grosime, u0, u1, loc):
    """Un tub curbat (bucată de inel) în planul XZ, de la unghiul u0 la u1 (grade)."""
    bm = bmesh.new()
    pasi, felii = 32, 16
    inele = []
    for i in range(pasi + 1):
        u = math.radians(u0 + (u1 - u0) * i / pasi)
        centru = mathutils.Vector((math.cos(u) * raza, 0, math.sin(u) * raza))
        afara = mathutils.Vector((math.cos(u), 0, math.sin(u)))
        sus = mathutils.Vector((0, 1, 0))
        inel = []
        for j in range(felii):
            v = 2 * math.pi * j / felii
            inel.append(bm.verts.new(centru + (afara * math.cos(v) + sus * math.sin(v)) * grosime))
        inele.append(inel)
    for i in range(pasi):
        for j in range(felii):
            a, b = inele[i][j], inele[i][(j + 1) % felii]
            c, d = inele[i + 1][(j + 1) % felii], inele[i + 1][j]
            bm.faces.new((a, b, c, d))
    for inel in (inele[0], inele[-1]):
        bm.faces.new(inel)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(nume)
    bm.to_mesh(me)
    bm.free()
    o = obiect(nume, me, colectie, material)
    o.location = loc
    return o


def grup(colectie, rot_z):
    gol = bpy.data.objects.new(colectie.name + "_Grup", None)
    colectie.objects.link(gol)
    for o in list(colectie.objects):
        if o is not gol:
            o.parent = gol
    gol.rotation_euler = (0, 0, rot_z)
    return gol


def difuzor(c):
    """Difuzorul, privit din față (în planul XZ), cu pâlnia spre dreapta (+X)."""
    cutie("Corp", c, BLEUMARIN, (0.36, 0.36, 0.5), (-0.42, 0, 0), rotunjire=0.06)
    # pâlnia: un con culcat pe axa X, care se deschide spre dreapta
    con("Palnie", c, ALB, 0.2, 0.62, 0.5, (-0.02, 0, 0), rot=(0, math.radians(90), 0))
    cutie("Gratar", c, CYAN, (0.04, 0.3, 0.3), (-0.62, 0, 0), rotunjire=0.02)


# ---------------- Sunet: difuzor + două unde ----------------
c = colectie_noua("Sunet")
difuzor(c)
arc("Unda1", c, CYAN, 0.42, 0.065, -45, 45, (0.12, 0, 0))
arc("Unda2", c, CYAN, 0.72, 0.065, -45, 45, (0.12, 0, 0))
grup(c, SPRE_CAMERA)

# ---------------- FaraMuzica: difuzor + o singură undă ----------------
c = colectie_noua("FaraMuzica")
difuzor(c)
arc("Unda1", c, CYAN, 0.42, 0.065, -45, 45, (0.12, 0, 0))
grup(c, SPRE_CAMERA)

# ---------------- FaraSunet: difuzor + X ----------------
c = colectie_noua("FaraSunet")
difuzor(c)
cutie("X1", c, CYAN, (0.6, 0.13, 0.13), (0.62, 0, 0), rot=(0, math.radians(45), 0), rotunjire=0.04)
cutie("X2", c, CYAN, (0.6, 0.13, 0.13), (0.62, 0, 0), rot=(0, math.radians(-45), 0), rotunjire=0.04)
grup(c, SPRE_CAMERA)


# ---------------- randarea ----------------
def incadreaza(colectie):
    dg = bpy.context.evaluated_depsgraph_get()
    puncte = []
    for o in colectie.objects:
        if o.type != "MESH":
            continue
        ev = o.evaluated_get(dg)
        puncte += [ev.matrix_world @ mathutils.Vector(v) for v in ev.bound_box]
    mn = mathutils.Vector([min(p[i] for p in puncte) for i in range(3)])
    mx = mathutils.Vector([max(p[i] for p in puncte) for i in range(3)])
    centru = (mn + mx) / 2
    raza = (mx - mn).length / 2
    fov = 2 * math.atan(36 / 2 / cam.data.lens)
    cam.location = centru + DIRECTIE * (raza / math.sin(fov / 2) * UMPLERE)
    cam.rotation_euler = (-DIRECTIE).to_track_quat("-Z", "Y").to_euler()


iconite = [c for c in sc.collection.children if c.name.startswith("Ic_")]
for nume in NUME:
    colectie = bpy.data.collections["Ic_" + nume]
    for c in iconite:
        c.hide_render = c is not colectie
    incadreaza(colectie)
    sc.render.filepath = os.path.join(dosar, nume + ".png")
    bpy.ops.render.render(write_still=True, scene=SCENA)
    print("randat:", sc.render.filepath)

for c in iconite:
    c.hide_render = False
bpy.ops.wm.save_mainfile()
print("salvat:", bpy.data.filepath)
