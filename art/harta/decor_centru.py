# Piesele din centrul nucleului (rulat în DecorKit.blend după kit_unelte și decor_piese):
#   Receptie       pupitrul curbat al lui Dot, cu ecrane (Dot stă în spatele lui, spre +Y)
#   MasaHarta      masă rotundă cu macheta holografică a stației: nucleul și cele 6 module,
#                  fiecare modul obiect separat (Masa_<Zona>), ca în Roblox să primească
#                  culoarea zonei și să se poată aprinde din script
#   Drona          dronă mică, care zboară pe trasee deasupra capului (animată din script)
#   RobotCuratenie robot rotund care se plimbă pe podea (animat din script)
# Aceleași reguli ca la kit: 1 unitate = 1 stud, Z în sus, originea jos, la mijloc.
import bpy, bmesh, math
from mathutils import Vector, Matrix

def arc_prisma(parinte, mat, r_int, r_ext, unghi0, unghi1, z0, z1, seg=12, nume=None):
    """Bucată de inel (arc gros), între razele r_int și r_ext și unghiurile date (radiani)."""
    pts = []
    for i in range(seg + 1):
        a = unghi0 + (unghi1 - unghi0) * i / seg
        pts.append((math.cos(a) * r_ext, math.sin(a) * r_ext))
    for i in range(seg, -1, -1):
        a = unghi0 + (unghi1 - unghi0) * i / seg
        pts.append((math.cos(a) * r_int, math.sin(a) * r_int))
    return prisma(parinte, mat, pts, z0, z1, nume)

def separat(parinte, obiect, nume):
    """Scoate un obiect de sub unirea pe material: îl redenumește ca să rămână separat."""
    obiect.name = nume
    obiect.data.name = nume
    return obiect

# ---------------- recepția lui Dot ----------------
def receptie(x):
    p = piesa("Receptie", (x, 0, 0))
    a0, a1 = math.radians(200), math.radians(340)  # arcul e în fața lui Dot (spre −Y)
    arc_prisma(p, "Bleumarin", 4.2, 5.4, a0, a1, 0, 0.25)                    # soclu
    arc_prisma(p, "Alb", 4.3, 5.25, a0, a1, 0.25, 3.0)                       # corpul
    arc_prisma(p, "Cyan", 5.25, 5.33, a0, a1, 0.55, 0.75)                    # dunga de jos
    arc_prisma(p, "Accent", 5.25, 5.3, math.radians(235), math.radians(305), 1.3, 2.4)  # panoul din față (culoarea stației)
    arc_prisma(p, "Bleumarin", 3.9, 5.7, a0, a1, 3.0, 3.25)                  # blatul
    arc_prisma(p, "Cyan", 5.6, 5.72, a0, a1, 3.05, 3.2)                      # muchia blatului
    # două ecrane pe blat, înclinate spre vizitator
    for unghi in (math.radians(245), math.radians(295)):
        c = Vector((math.cos(unghi) * 4.6, math.sin(unghi) * 4.6, 3.25))
        rama = cutie(p, "Gri", (-0.9, -0.08, 0), (0.9, 0.08, 1.2), tesire=0.04)
        ecran = cutie(p, "Accent", (-0.78, -0.1, 0.12), (0.78, -0.08, 1.08))
        m = Matrix.Translation(c) @ Matrix.Rotation(unghi + math.pi / 2, 4, "Z") @ Matrix.Rotation(math.radians(-15), 4, "X")
        rama.data.transform(m); ecran.data.transform(m)
    uneste(p)

# ---------------- masa cu macheta stației ----------------
MODULE = [  # (nume, x, y) în macheta de 1:28 (nucleul în mijloc, ca în joc: Y = −Z din Roblox)
    ("ScanLab", -1.15, 2.3), ("BrainGym", 1.15, 2.3), ("PrecisionTrack", 2.75, 0.0),
    ("BalancePark", -1.15, -2.3), ("Arena", 1.15, -2.3), ("ShieldBase", -2.75, 0.0),
]

def masa_harta(x):
    p = piesa("MasaHarta", (x, 0, 0))
    cilindru(p, "Bleumarin", 1.6, 0, 0.3, laturi=12, r_sus=1.4)            # talpa
    cilindru(p, "Gri", 0.7, 0.3, 2.6, laturi=10, r_sus=0.55)               # piciorul
    cilindru(p, "Alb", 3.4, 2.6, 3.0, laturi=24, r_sus=3.6)                # blatul
    inel(p, "Cyan", 3.6, 2.82, gros=0.1, inalt=0.14, laturi=24)            # marginea
    cilindru(p, "Sticla", 3.3, 3.0, 3.05, laturi=24)                       # placa holografică
    uneste(p)
    # macheta: plutește deasupra blatului; scara 1:28
    z = 3.4
    nucleu = cutie(p, "Cyan", (-0.95, -0.72, z), (0.95, 0.72, z + 0.45), tesire=0.04)
    separat(p, nucleu, "Masa_Nucleu")
    for nume, mx, my in MODULE:
        lat = 0.68 if nume == "BalancePark" else 0.58
        o = cutie(p, "Accent", (mx - lat, my - lat, z), (mx + lat, my + lat, z + 0.4), tesire=0.04)
        separat(p, o, "Masa_" + nume)
        # tunelul spre nucleu: o bară subțire
        d = Vector((mx, my, 0))
        lung = d.length - 1.4
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.scale(bm, vec=(0.22, lung, 0.18), verts=bm.verts)
        bmesh.ops.transform(bm, matrix=Matrix.Translation(d * 0.5 + Vector((0, 0, z + 0.25)))
                            @ Matrix.Rotation(math.atan2(d.y, d.x) - math.pi / 2, 4, "Z"), verts=bm.verts)
        _obiect(p, "Masa_Tunel_" + nume, bm, "Sticla")

# ---------------- drona ----------------
def drona(x):
    p = piesa("Drona", (x, 0, 0))
    sfera(p, "Alb", 0.7, (0, 0, 0.6), sub=2, scara=(1, 1, 0.65))           # corpul
    cutie(p, "Bleumarin", (-0.42, -0.62, 0.42), (0.42, -0.4, 0.8), tesire=0.05)  # fața
    sfera(p, "Cyan", 0.16, (0, -0.66, 0.62), sub=1)                         # ochiul
    for k in range(4):
        a = math.radians(45 + 90 * k)
        c = Vector((math.cos(a) * 0.95, math.sin(a) * 0.95, 0.75))
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.scale(bm, vec=(0.7, 0.12, 0.08), verts=bm.verts)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((c.x * 0.55, c.y * 0.55, 0.72)) @ Matrix.Rotation(a, 4, "Z"), verts=bm.verts)
        _obiect(p, "Gri", bm, "Gri")                                         # brațul
        cilindru(p, "Bleumarin", 0.36, 0.78, 0.86, laturi=10, centru=(c.x, c.y))  # elicea (disc)
        inel(p, "Cyan", 0.36, 0.78, gros=0.04, inalt=0.06, laturi=10).data.transform(Matrix.Translation((c.x, c.y, 0)))
    uneste(p)

# ---------------- robotul de curățenie ----------------
def robot_curatenie(x):
    p = piesa("RobotCuratenie", (x, 0, 0))
    cilindru(p, "Bleumarin", 1.25, 0.08, 0.3, laturi=16)                    # baza
    cilindru(p, "Alb", 1.2, 0.3, 0.75, laturi=16, r_sus=1.05)               # corpul
    inel(p, "Cyan", 1.21, 0.42, gros=0.05, inalt=0.1, laturi=16)            # dunga
    cilindru(p, "Gri", 0.55, 0.75, 0.95, laturi=12, r_sus=0.45)             # capacul
    sfera(p, "Cyan", 0.14, (0, -0.5, 0.95), sub=1)                          # ochiul (în față, −Y)
    cilindru(p, "Gri", 0.03, 0.95, 1.6, laturi=5, centru=(0.25, 0.1))       # antena
    sfera(p, "Accent", 0.09, (0.25, 0.1, 1.65), sub=1)
    uneste(p)

X0 = 300
receptie(X0); masa_harta(X0 + 16); drona(X0 + 28); robot_curatenie(X0 + 34)
