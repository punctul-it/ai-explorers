# Randează iconițele din Iconite.blend ca PNG-uri transparente (512x512) în art/ui/iconite/.
# Fiecare iconiță e o colecție „Ic_<Nume>” în scena „Iconite”; camera se așază singură
# astfel încât iconița să umple cadrul, mereu din aceeași direcție (ca toate să arate la fel).
#
# Folosire: deschide Iconite.blend în Blender, apoi Scripting > Open > acest fișier > Run.
# Sau din linia de comandă:
#   blender -b art/ui/Iconite.blend --python art/ui/randeaza_iconite.py
#
# Iconiță nouă: fă o colecție „Ic_<Nume>” în scena „Iconite”, folosește materialele
# Ic_Alb, Ic_Bleumarin, Ic_Cyan (stilul Punctul IT) și rulează din nou scriptul.

import math
import os

import bpy
import mathutils

SCENA = "Iconite"
DIRECTIE = mathutils.Vector((5.2, -8.5, 5.0)).normalized()  # de unde privește camera
UMPLERE = 0.92  # sub 1: iconița umple mai mult din cadru

sc = bpy.data.scenes[SCENA]
cam = sc.camera
dosar = os.path.join(os.path.dirname(bpy.data.filepath), "iconite")
os.makedirs(dosar, exist_ok=True)


def incadreaza(colectie):
    """Mută camera ca să cuprindă toată colecția."""
    dg = bpy.context.evaluated_depsgraph_get()
    puncte = []
    for o in colectie.objects:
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
for colectie in iconite:
    for c in iconite:
        c.hide_render = c is not colectie
    incadreaza(colectie)
    sc.render.filepath = os.path.join(dosar, colectie.name[3:] + ".png")
    bpy.ops.render.render(write_still=True, scene=SCENA)
    print("randat:", sc.render.filepath)
