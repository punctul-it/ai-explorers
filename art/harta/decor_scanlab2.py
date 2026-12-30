# Decorul Scan Lab, partea a doua (rulat după decor_scanlab): piesele care fac laboratorul
# să arate „locuit” și să explice ce se întâmplă acolo.
#   EcranScan     (refăcut) ecranul de perete arată cum recunoaște un AI un obiect: un măr
#                 desenat clar, cu colțurile chenarului de detecție și eticheta deasupra;
#                 în dreapta, o listă de exemple cu ✓ / ✗. În Roblox, textele (eticheta,
#                 titlul) se pun cu SurfaceGui, ca să fie clare; aici sunt doar pentru machetă.
#   SemnZona      panoul „SCAN LAB” cu lupa, deasupra ecranului
#   RackDate      dulap de servere cu leduri (datele laboratorului)
#   BratRobotic   braț robotic care ține un măr, lângă sacii de sortare
#   Conducta      țeava care coboară din tavan în capacul unui tub
import bpy, bmesh, math
from mathutils import Vector, Matrix

MAT["Rosu"] = material("St_Rosu", "D72D2D", 0, 0.45)
MAT["Verde"] = material("St_Verde", "78C83C", 0, 0.45)
MAT["EcranFond"] = material("St_EcranFond", "0B1A2C", 0, 0.3)
MAT["Ok"] = material("St_Ok", "4BE07A", 0, 0.3, emisie=3)       # bifa verde (Neon în Roblox)
MAT["Nu"] = material("St_Nu", "FF4D5E", 0, 0.3, emisie=3)       # X-ul roșu (Neon în Roblox)

def plan_poligon(parinte, mat, puncte, y, gros=0.03):
    """Un poligon plat pe fața ecranului (puncte (x, z)), gros de „gros” spre −Y."""
    bm = bmesh.new()
    fata = [bm.verts.new((x, y - gros, z)) for x, z in puncte]
    spate = [bm.verts.new((x, y, z)) for x, z in puncte]
    bm.faces.new(fata)
    bm.faces.new(list(reversed(spate)))
    n = len(puncte)
    for i in range(n):
        bm.faces.new((fata[i], spate[i], spate[(i + 1) % n], fata[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obiect(parinte, mat, bm, mat)

def contur_mar(cx, cz, r, pasi=28):
    """Silueta unui măr: cerc cu o mică adâncitură sus și una jos."""
    pts = []
    for i in range(pasi):
        a = i / pasi * math.tau
        rr = r * (1 - 0.16 * max(0, math.sin(a)) ** 8 - 0.06 * max(0, -math.sin(a)) ** 10)
        pts.append((cx + math.cos(a) * rr * 1.05, cz + math.sin(a) * rr * 0.95))
    return pts

def colt(parinte, mat, x, z, sx, sz, y, l=0.9, g=0.14):
    """Colțul unui chenar de detecție (L), orientat spre (sx, sz)."""
    cutie(parinte, mat, (min(x, x + sx * l), y - 0.05, z - g / 2), (max(x, x + sx * l), y - 0.02, z + g / 2))
    cutie(parinte, mat, (x - g / 2, y - 0.05, min(z, z + sz * l)), (x + g / 2, y - 0.02, max(z, z + sz * l)))

def bifa(parinte, x, z, y, ok):
    if ok:
        plan_poligon(parinte, "Ok", [(x - 0.35, z), (x - 0.12, z - 0.25), (x + 0.38, z + 0.3), (x + 0.27, z + 0.4), (x - 0.12, z - 0.05), (x - 0.25, z + 0.1)], y)
    else:
        for s in (1, -1):
            bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
            bmesh.ops.scale(bm, vec=(0.75, 0.03, 0.14), verts=bm.verts)
            bmesh.ops.transform(bm, matrix=Matrix.Translation((x, y - 0.035, z)) @ Matrix.Rotation(math.radians(45 * s), 4, "Y"), verts=bm.verts)
            _obiect(parinte, "Nu", bm, "Nu")

def ecran_scan(x):
    """Ecranul de perete; spatele lui e la Y = 0 (lipit de perete), fața spre −Y."""
    p = piesa("EcranScan", (x, 0, 0))
    L, H, Z0 = 12.0, 7.0, 4.0
    cutie(p, "Bleumarin", (-L / 2 - 0.4, -0.5, Z0 - 0.4), (L / 2 + 0.4, 0, Z0 + H + 0.4), tesire=0.12)
    cutie(p, "EcranFond", (-L / 2, -0.55, Z0), (L / 2, -0.5, Z0 + H))
    cutie(p, "Cyan", (-L / 2 - 0.4, -0.56, Z0 - 0.4), (L / 2 + 0.4, -0.5, Z0 - 0.22))
    y = -0.56
    # stânga: mărul, desenat clar (corp, lumină, frunză, codiță)
    cx, cz, r = -2.4, Z0 + 3.0, 1.75
    plan_poligon(p, "Rosu", contur_mar(cx, cz, r), y)
    plan_poligon(p, "Alb", contur_mar(cx - 0.75, cz + 0.55, 0.32, 12), y - 0.03)            # luciul
    plan_poligon(p, "Trunchi", [(cx - 0.08, cz + r * 0.8), (cx + 0.08, cz + r * 0.8), (cx + 0.25, cz + r * 1.35), (cx + 0.1, cz + r * 1.38)], y)
    plan_poligon(p, "Verde", [(cx + 0.15, cz + r * 1.1), (cx + 0.9, cz + r * 1.45), (cx + 1.3, cz + r * 1.25), (cx + 0.7, cz + r * 1.05)], y)
    # chenarul de detecție: patru colțuri, puțin mai mare decât mărul
    bx0, bx1, bz0, bz1 = cx - r - 0.5, cx + r + 0.5, cz - r - 0.45, cz + r + 0.75
    colt(p, "Ok", bx0, bz0, 1, 1, y); colt(p, "Ok", bx1, bz0, -1, 1, y)
    colt(p, "Ok", bx0, bz1, 1, -1, y); colt(p, "Ok", bx1, bz1, -1, -1, y)
    # eticheta de deasupra chenarului (textul „MĂR 98%” e în SurfaceGui, în Roblox)
    cutie(p, "Ok", (bx0, y - 0.04, bz1 + 0.12), (bx0 + 3.4, y - 0.01, bz1 + 0.85))
    # linia de scanare
    cutie(p, "Accent", (bx0 - 0.2, y - 0.06, cz + 0.6), (bx1 + 0.2, y - 0.03, cz + 0.72))
    # dreapta: lista de exemple — un măr ✓, o minge ✗, un măr verde ✓
    for k, (mat, ok) in enumerate((("Rosu", True), ("Albastru", False), ("Verde", True))):
        zr = Z0 + 5.4 - k * 1.7
        cutie(p, "Bleumarin", (1.6, y - 0.02, zr - 0.7), (5.6, y, zr + 0.7))
        if mat == "Albastru":
            plan_poligon(p, mat, [(2.4 + math.cos(a) * 0.5, zr + math.sin(a) * 0.5) for a in [i / 16 * math.tau for i in range(16)]], y - 0.02)
        else:
            plan_poligon(p, mat, contur_mar(2.4, zr, 0.5, 16), y - 0.02)
        for w in (1.5, 1.0):
            cutie(p, "Accent", (3.2, y - 0.04, zr + (0.2 if w == 1.5 else -0.15)), (3.2 + w, y - 0.02, zr + (0.32 if w == 1.5 else -0.05)))
        bifa(p, 5.05, zr, y - 0.02, ok)
    uneste(p)

def semn_zona(x):
    """Panoul cu numele zonei (textul în Roblox, cu SurfaceGui) și lupa în neon."""
    p = piesa("SemnZona", (x, 0, 0))
    cutie(p, "Bleumarin", (-5.5, -0.4, 0), (5.5, 0, 2.6), tesire=0.1)
    cutie(p, "Accent", (-5.5, -0.42, 0), (5.5, -0.38, 0.14))
    cutie(p, "Accent", (-5.5, -0.42, 2.46), (5.5, -0.38, 2.6))
    # lupa: inel + mâner, în stânga panoului
    o = inel(p, "Accent", 0.55, 0, gros=0.16, inalt=0.12, laturi=20)
    o.data.transform(Matrix.Translation((-4.3, -0.42, 1.45)) @ Matrix.Rotation(math.radians(90), 4, "X"))
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=(0.22, 0.1, 0.8), verts=bm.verts)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((-3.65, -0.45, 0.75)) @ Matrix.Rotation(math.radians(45), 4, "Y"), verts=bm.verts)
    _obiect(p, "Accent", bm, "Accent")
    uneste(p)

def rack_date(x):
    p = piesa("RackDate", (x, 0, 0))
    cutie(p, "Bleumarin", (-1.6, -1.2, 0), (1.6, 1.2, 9.0), tesire=0.1)
    cutie(p, "Gri", (-1.4, -1.22, 0.3), (1.4, -1.2, 8.7))
    for k in range(10):
        z = 0.7 + k * 0.8
        cutie(p, "EcranFond", (-1.25, -1.26, z), (1.25, -1.22, z + 0.6))
        for j in range(4):
            cutie(p, "Accent" if (k + j) % 3 else "Ok", (-1.05 + j * 0.3, -1.29, z + 0.22), (-0.9 + j * 0.3, -1.26, z + 0.36))
        cutie(p, "Gri", (0.2, -1.28, z + 0.15), (1.1, -1.25, z + 0.45))
    cutie(p, "Cyan", (-1.62, -1.22, 8.75), (1.62, 1.22, 8.9))
    uneste(p)

def brat_robotic(x):
    """Braț robotic: bază, două segmente, încheieturi și un clește care ține un măr.
    Stă pe podea; brațul se întinde spre −Y."""
    p = piesa("BratRobotic", (x, 0, 0))
    cilindru(p, "Bleumarin", 1.4, 0, 0.6, laturi=16, r_sus=1.2)
    cilindru(p, "Gri", 0.9, 0.6, 1.6, laturi=12)
    inel(p, "Accent", 0.92, 1.0, gros=0.05, inalt=0.12, laturi=12)
    sfera(p, "Bleumarin", 0.7, (0, 0, 1.9), sub=2)
    # segmentul 1: urcă înclinat spre −Y
    def segment(a, b, gros, mat):
        a, b = Vector(a), Vector(b)
        d = b - a
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.scale(bm, vec=(gros, gros, d.length), verts=bm.verts)
        rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
        bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ rot, verts=bm.verts)
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.08, segments=1, affect="EDGES", clamp_overlap=True)
        return _obiect(p, mat, bm, mat)
    j1, j2, j3 = (0, 0, 1.9), (0, -1.6, 5.2), (0, -4.2, 4.0)
    segment(j1, j2, 0.7, "Alb")
    sfera(p, "Bleumarin", 0.55, j2, sub=2)
    segment(j2, j3, 0.55, "Alb")
    sfera(p, "Bleumarin", 0.42, j3, sub=2)
    cutie(p, "Accent", (-0.15, -1.0, 3.3), (0.15, -0.7, 3.9))                      # led pe braț
    # clește: două degete sub încheietură, cu mărul între ele
    for s in (-1, 1):
        segment((s * 0.25, -4.2, 3.7), (s * 0.45, -4.3, 2.7), 0.18, "Gri")
    mar(p, "Rosu", (0, -4.3, 2.55), r=0.42)
    uneste(p)

def conducta(x, inaltime=6.0):
    """Țeavă: coboară vertical „inaltime” studs, cu două coliere luminoase."""
    p = piesa("Conducta", (x, 0, 0))
    cilindru(p, "Gri", 0.35, 0, inaltime, laturi=10)
    for z in (0.6, inaltime - 0.8):
        cilindru(p, "Bleumarin", 0.48, z, z + 0.35, laturi=10)
        inel(p, "Cyan", 0.49, z + 0.12, gros=0.04, inalt=0.1, laturi=10)
    uneste(p)

X0 = 480
ecran_scan(X0); semn_zona(X0 + 16); rack_date(X0 + 30); brat_robotic(X0 + 38); conducta(X0 + 46)
