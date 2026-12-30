# Iconițe noi, modelate din cod: cele pentru butoanele de emote din lobby (StarterGui.Emote),
# fila „Extra” (accesorii) din Atelier și lacătul pieselor-recompensă. Emote: Salut (o mână care
# face cu mâna), Dans (două note muzicale) și Salt (o rachetă). Le modelează în
# Iconite.blend ca toate celelalte iconițe (colecții Ic_<Nume>, materialele Ic_Alb,
# Ic_Bleumarin, Ic_Cyan), le randează în iconite/<Nume>.png și salvează fișierul.
# Înlocuiesc emoji-urile de pe butoane (arătau diferit pe fiecare telefon și nu se
# potriveau cu restul interfeței).
#
# Folosire (fără interfață):
#   blender -b art/ui/Iconite.blend --python art/ui/iconite_emote.py
# Colecțiile vechi cu aceleași nume sunt șterse și refăcute, deci scriptul se poate
# rula de câte ori vrei.

import math
import os

import bmesh
import bpy
import mathutils

SCENA = "Iconite"
DIRECTIE = mathutils.Vector((5.2, -8.5, 5.0)).normalized()  # ca în randeaza_iconite.py
UMPLERE = 0.92
NUME = ["Salut", "Dans", "Salt"]

sc = bpy.data.scenes[SCENA]
cam = sc.camera
dosar = os.path.join(os.path.dirname(bpy.data.filepath), "iconite")

ALB = bpy.data.materials["Ic_Alb"]
BLEUMARIN = bpy.data.materials["Ic_Bleumarin"]
CYAN = bpy.data.materials["Ic_Cyan"]

# unghiul spre cameră, în plan (iconițele „plate” se întorc spre privitor)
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


def cilindru(nume, colectie, material, raza, lungime, loc, rot=(0, 0, 0), rotunjire=0.0, raza2=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=40, radius1=raza, radius2=raza if raza2 is None else raza2,
                          depth=lungime)
    me = bpy.data.meshes.new(nume)
    bm.to_mesh(me)
    bm.free()
    o = obiect(nume, me, colectie, material, rotunjire)
    o.location = loc
    o.rotation_euler = rot
    return o


def sfera(nume, colectie, material, raza, loc, scara=(1, 1, 1), rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=24, radius=raza)
    me = bpy.data.meshes.new(nume)
    bm.to_mesh(me)
    bm.free()
    o = obiect(nume, me, colectie, material)
    o.location = loc
    o.scale = scara
    o.rotation_euler = rot
    return o


def arc(nume, colectie, material, raza, grosime, u0, u1, loc, rot=(0, 0, 0)):
    """Un tub curbat (bucată de inel), în planul XZ, de la unghiul u0 la u1 (grade)."""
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
    o.rotation_euler = rot
    return o


def grup(colectie, rot_z):
    """Toate obiectele colecției, rotite împreună spre cameră (un părinte gol)."""
    gol = bpy.data.objects.new(colectie.name + "_Grup", None)
    colectie.objects.link(gol)
    for o in list(colectie.objects):
        if o is not gol:
            o.parent = gol
    gol.rotation_euler = (0, 0, rot_z)
    return gol


# ---------------- Salut: o mână deschisă, cu două arcuri de mișcare ----------------
def deget(nume, colectie, raza, lungime, baza, unghi):
    """Un deget: cilindru cu vârf rotund, pornind din „baza”, înclinat cu „unghi” (grade) în planul XZ."""
    u = math.radians(unghi)
    directie = mathutils.Vector((math.sin(u), 0, math.cos(u)))
    mijloc = mathutils.Vector(baza) + directie * (lungime / 2)
    cilindru(nume, colectie, ALB, raza, lungime, mijloc, (0, u, 0))
    sfera(nume + "_Varf", colectie, ALB, raza, mathutils.Vector(baza) + directie * lungime)


c = colectie_noua("Salut")
cutie("Palma", c, ALB, (1.3, 0.46, 1.15), (0, 0, 0), rotunjire=0.24)
for k, (x, lung, unghi) in enumerate([(-0.45, 0.72, -9), (-0.15, 0.88, -3), (0.15, 0.84, 3), (0.45, 0.66, 9)]):
    deget("Deget%d" % k, c, 0.16, lung, (x, 0, 0.42), unghi)
deget("Deget_Mare", c, 0.18, 0.55, (-0.5, 0, -0.12), -58)
cilindru("Incheietura", c, BLEUMARIN, 0.46, 0.38, (0, 0, -0.68), (0, 0, 0), rotunjire=0.08)
arc("Miscare1", c, CYAN, 1.75, 0.07, 25, 70, (0, 0, 0.25))
arc("Miscare2", c, CYAN, 2.15, 0.07, 30, 62, (0, 0, 0.25))
arc("Miscare3", c, CYAN, 1.75, 0.07, 110, 155, (0, 0, 0.25))
grup(c, SPRE_CAMERA)

# ---------------- Dans: două note muzicale legate ----------------
c = colectie_noua("Dans")
for k, x in enumerate([-0.6, 0.6]):
    z = -0.15 * k
    sfera("Nota%d" % k, c, ALB, 0.42, (x - 0.28, 0, -0.95 + z), scara=(1.2, 0.55, 0.85), rot=(0, math.radians(25), 0))
    cilindru("Coada%d" % k, c, ALB, 0.07, 1.75 - z * 2, (x + 0.12, 0, -0.1 + z * 0.0 - (0 if k == 0 else 0.07)))
cutie("Bara1", c, CYAN, (1.38, 0.2, 0.22), (0.12, 0, 0.78), rot=(0, math.radians(8), 0), rotunjire=0.05)
cutie("Bara2", c, CYAN, (1.38, 0.2, 0.22), (0.12, 0, 0.42), rot=(0, math.radians(8), 0), rotunjire=0.05)
grup(c, SPRE_CAMERA)

# ---------------- Salt: o rachetă care pornește în sus ----------------
c = colectie_noua("Salt")
cilindru("Corp", c, ALB, 0.42, 1.5, (0, 0, 0), rotunjire=0.06)
cilindru("Varf", c, CYAN, 0.42, 0.75, (0, 0, 1.12), raza2=0.02)
cilindru("Fereastra", c, BLEUMARIN, 0.17, 0.12, (0, -0.4, 0.25), rot=(math.radians(90), 0, 0), rotunjire=0.03)
cilindru("Duza", c, BLEUMARIN, 0.3, 0.25, (0, 0, -0.85), raza2=0.38)
for k in range(3):
    u = math.radians(90 + k * 120)
    aripa = cutie("Aripa%d" % k, c, BLEUMARIN, (0.1, 0.42, 0.55), (math.cos(u) * 0.48, math.sin(u) * 0.48, -0.55),
                  rot=(0, 0, u + math.pi / 2), rotunjire=0.04)
flacara = cilindru("Flacara", c, CYAN, 0.3, 0.8, (0, 0, -1.38), raza2=0.0)
flacara.rotation_euler = (math.pi, 0, 0)
gr = grup(c, SPRE_CAMERA)
gr.rotation_euler = (0, math.radians(-28), SPRE_CAMERA)  # înclinată, în zbor


# ---------------- FilaAccesoriu: un joben (fila „Extra” din Atelier) ----------------
c = colectie_noua("FilaAccesoriu")
cilindru("Bor", c, BLEUMARIN, 1.25, 0.14, (0, 0, 0), rotunjire=0.05)
cilindru("Calapod", c, ALB, 0.78, 1.2, (0, 0, 0.66), rotunjire=0.06)
cilindru("Panglica", c, CYAN, 0.8, 0.22, (0, 0, 0.2))
grup(c, SPRE_CAMERA)

# ---------------- Lacat: pe piesele-recompensă încă blocate ----------------
c = colectie_noua("Lacat")
cutie("Corp", c, ALB, (1.3, 0.55, 1.0), (0, 0, 0), rotunjire=0.16)
arc("Toarta", c, BLEUMARIN, 0.42, 0.12, 0, 180, (0, 0, 0.5))
cilindru("PiciorStang", c, BLEUMARIN, 0.12, 0.3, (-0.42, 0, 0.5))
cilindru("PiciorDrept", c, BLEUMARIN, 0.12, 0.3, (0.42, 0, 0.5))
cilindru("Gaura", c, CYAN, 0.13, 0.1, (0, -0.28, 0.08), rot=(math.radians(90), 0, 0))
cutie("Fanta", c, CYAN, (0.1, 0.1, 0.26), (0, -0.28, -0.12))
grup(c, SPRE_CAMERA)

NUME += ["FilaAccesoriu", "Lacat"]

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
