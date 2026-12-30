# Decorul modulului Scan Lab: un laborator de date (rulat în Blender după kit_unelte,
# decor_piese și decor_centru). Aceleași reguli ca la kit: 1 unitate = 1 stud, Z în sus,
# câte un obiect pe material, originea jos, la mijloc (la ecran: mijlocul de jos, lipit de perete).
#   TubSpecimen   tub de sticlă cu lichid luminos și un exemplu (măr) care plutește înăuntru
#   RaftExemple   raft cu cutii de exemple: mere roșii, mere verzi, mingi albastre
#   ScanerArc     arc de scanare, ca la aeroport: treci prin el la intrare
#   MasaLaborator masă de laborator cu un aparat de scanat și o lupă
#   EcranScan     ecran mare de perete: un măr scanat, cu grilă și bara de potrivire
import bpy, bmesh, math
from mathutils import Vector, Matrix

MAT["Rosu"] = material("St_Rosu", "D72D2D", 0, 0.45)
MAT["Verde"] = material("St_Verde", "78C83C", 0, 0.45)
MAT["Albastru"] = material("St_Albastru", "2E7DE0", 0, 0.4)
MAT["EcranFond"] = material("St_EcranFond", "0B1A2C", 0, 0.3)
MAT["Lichid"] = material("St_Lichid", "3A9BFF", 0, 0.1, emisie=0.8, alfa=0.35)

def mar(parinte, mat, centru, r=0.55, sub=2):
    """Un măr low-poly: sferă turtită + codiță."""
    sfera(parinte, mat, r, centru, sub=sub, scara=(1, 1, 0.88))
    c = Vector(centru)
    cilindru(parinte, "Trunchi", 0.05, c.z + r * 0.75, c.z + r * 1.15, laturi=5, centru=(c.x, c.y))

def tub_specimen(x):
    p = piesa("TubSpecimen", (x, 0, 0))
    cilindru(p, "Bleumarin", 1.6, 0, 0.7, laturi=16, r_sus=1.5)          # soclu
    inel(p, "Cyan", 1.52, 0.5, gros=0.06, inalt=0.1, laturi=16)
    cilindru(p, "Lichid", 1.08, 0.7, 4.9, laturi=16)                      # lichidul (Neon, transparent în Roblox)
    cilindru(p, "Sticla", 1.25, 0.7, 5.6, laturi=16)                      # tubul
    cilindru(p, "Gri", 1.4, 5.6, 6.1, laturi=16, r_sus=1.2)               # capacul
    cilindru(p, "Bleumarin", 0.5, 6.1, 6.5, laturi=10)
    mar(p, "Rosu", (0, 0, 3.0), r=0.6)                                    # exemplul care plutește
    uneste(p)

def raft_exemple(x):
    p = piesa("RaftExemple", (x, 0, 0))
    L, A, H = 8.0, 2.0, 7.0
    for sx in (-L / 2, L / 2 - 0.25):
        cutie(p, "Gri", (sx, -A / 2, 0), (sx + 0.25, A / 2, H), tesire=0.04)   # stâlpii
    cutie(p, "Bleumarin", (-L / 2, A / 2 - 0.15, 0), (L / 2, A / 2, H))         # spatele
    rafturi = (0.4, 2.6, 4.8)
    for z in rafturi:
        cutie(p, "Alb", (-L / 2 + 0.25, -A / 2, z), (L / 2 - 0.25, A / 2 - 0.15, z + 0.2), tesire=0.03)
        cutie(p, "Cyan", (-L / 2 + 0.25, -A / 2 - 0.02, z + 0.05), (L / 2 - 0.25, -A / 2 + 0.02, z + 0.12))
    # cutiile cu exemple: pe fiecare raft câte două, cu alt fel de exemple
    exemple = (("Rosu", "mar"), ("Verde", "mar"), ("Albastru", "minge"), ("Rosu", "mar"), ("Albastru", "minge"), ("Verde", "mar"))
    k = 0
    for z in rafturi:
        for cx in (-1.9, 1.9):
            cutie(p, "Bleumarin", (cx - 1.5, -0.8, z + 0.2), (cx + 1.5, 0.6, z + 1.0), tesire=0.05)
            cutie(p, "Accent", (cx - 1.0, -0.82, z + 0.45), (cx + 1.0, -0.8, z + 0.6))      # eticheta luminoasă
            culoare, fel = exemple[k]; k += 1
            for dx in (-0.8, 0, 0.8):
                if fel == "mar":
                    mar(p, culoare, (cx + dx, -0.1, z + 1.25), r=0.4, sub=1)
                else:
                    sfera(p, culoare, 0.4, (cx + dx, -0.1, z + 1.25), sub=1)
    uneste(p)

def scaner_arc(x):
    p = piesa("ScanerArc", (x, 0, 0))
    L, H, G = 7.0, 8.5, 0.9                     # lățime, înălțime, grosimea stâlpilor
    for sx in (-L / 2, L / 2 - G):
        cutie(p, "Alb", (sx, -0.8, 0), (sx + G, 0.8, H), tesire=0.12)
        cutie(p, "Cyan", (sx + (G if sx < 0 else -0.06), -0.6, 0.6), (sx + (G + 0.06 if sx < 0 else 0), 0.6, H - 0.8))  # lumina de pe interior
    cutie(p, "Alb", (-L / 2, -0.8, H - G), (L / 2, 0.8, H + 0.6), tesire=0.12)          # grinda de sus
    cutie(p, "Gri", (-1.8, -1.0, H - 0.3), (1.8, 1.0, H + 0.9), tesire=0.1)             # carcasa scanerului
    cutie(p, "Accent", (-1.4, -1.02, H), (1.4, -1.0, H + 0.6))                          # ecranul de pe carcasă
    cutie(p, "Cyan", (-L / 2 + G, -0.05, H - G - 0.08), (L / 2 - G, 0.05, H - G))       # raza de scanare
    cutie(p, "Bleumarin", (-L / 2, -1.0, 0), (L / 2, 1.0, 0.12))                        # pragul
    uneste(p)

def masa_laborator(x):
    p = piesa("MasaLaborator", (x, 0, 0))
    cutie(p, "Bleumarin", (-3.0, -1.1, 0), (3.0, 1.1, 2.6), tesire=0.08)               # corpul
    cutie(p, "Cyan", (-2.8, -1.12, 2.2), (2.8, -1.1, 2.35))
    cutie(p, "Alb", (-3.2, -1.3, 2.6), (3.2, 1.3, 2.85), tesire=0.06)                  # blatul
    # aparatul de scanat: cutie cu fantă și ecran
    cutie(p, "Gri", (-2.6, -0.7, 2.85), (-0.6, 0.9, 4.2), tesire=0.1)
    cutie(p, "EcranFond", (-2.4, -0.72, 3.1), (-0.8, -0.7, 4.0))
    cutie(p, "Accent", (-2.2, -0.74, 3.5), (-1.0, -0.72, 3.62))
    # lupa pe suport
    cilindru(p, "Gri", 0.08, 2.85, 4.3, laturi=6, centru=(1.6, 0.3))
    o = inel(p, "Gri", 0.6, 0, gros=0.1, inalt=0.12, laturi=16)
    o.data.transform(Matrix.Translation((1.6, 0.3, 4.6)) @ Matrix.Rotation(math.radians(80), 4, "X"))
    s = cilindru(p, "Sticla", 0.6, -0.03, 0.03, laturi=16)
    s.data.transform(Matrix.Translation((1.6, 0.3, 4.6)) @ Matrix.Rotation(math.radians(80), 4, "X"))
    mar(p, "Verde", (1.6, -0.1, 3.3), r=0.4)                                           # exemplul de sub lupă
    uneste(p)

def ecran_scan(x):
    """Ecranul de perete; spatele lui e la Y = 0 (lipit de perete), fața spre −Y."""
    p = piesa("EcranScan", (x, 0, 0))
    L, H, Z0 = 12.0, 7.0, 4.0                                  # stă de la 4 la 11 studs înălțime
    cutie(p, "Bleumarin", (-L / 2 - 0.4, -0.5, Z0 - 0.4), (L / 2 + 0.4, 0, Z0 + H + 0.4), tesire=0.1)
    cutie(p, "EcranFond", (-L / 2, -0.55, Z0), (L / 2, -0.5, Z0 + H))
    cutie(p, "Cyan", (-L / 2 - 0.4, -0.55, Z0 - 0.4), (L / 2 + 0.4, -0.5, Z0 - 0.25))   # dunga de jos
    # grila (subțire, în culoarea zonei)
    for i in range(1, 6):
        gx = -L / 2 + i * L / 6
        cutie(p, "Accent", (gx - 0.03, -0.58, Z0 + 0.3), (gx + 0.03, -0.55, Z0 + H - 0.3))
    for j in range(1, 4):
        gz = Z0 + j * H / 4
        cutie(p, "Accent", (-L / 2 + 0.3, -0.58, gz - 0.03), (L / 2 - 0.3, -0.55, gz + 0.03))
    # mărul scanat: conturul din segmente, plus codița
    cx, cz, r = -1.5, Z0 + 3.6, 2.0
    n = 20
    for i in range(n):
        a0, a1 = i / n * math.tau, (i + 1) / n * math.tau
        def pt(a): return Vector((cx + math.cos(a) * r, -0.6, cz + math.sin(a) * r * 0.92 - (0.25 if abs(math.cos(a)) < 0.3 and math.sin(a) > 0 else 0)))
        a, b = pt(a0), pt(a1)
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.scale(bm, vec=((b - a).length + 0.05, 0.04, 0.14), verts=bm.verts)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ Matrix.Rotation(math.atan2(b.z - a.z, b.x - a.x), 4, "Y").inverted(), verts=bm.verts)
        _obiect(p, "Cyan", bm, "Cyan")
    cutie(p, "Cyan", (cx - 0.06, -0.62, cz + r * 0.85), (cx + 0.06, -0.6, cz + r * 1.3))
    # linia de scanare care trece peste măr
    cutie(p, "Accent", (cx - r - 0.6, -0.63, cz + 0.4), (cx + r + 0.6, -0.6, cz + 0.55))
    # bara „potrivire: măr”, în dreapta
    cutie(p, "Bleumarin", (2.4, -0.6, Z0 + 3.0), (5.4, -0.56, Z0 + 3.8))
    cutie(p, "Verde", (2.5, -0.62, Z0 + 3.1), (4.9, -0.6, Z0 + 3.7))
    for k, w in enumerate((2.6, 1.8, 2.2)):
        cutie(p, "Accent", (2.4, -0.6, Z0 + 5.0 + k * 0.5), (2.4 + w, -0.58, Z0 + 5.15 + k * 0.5))
    uneste(p)

X0 = 400
tub_specimen(X0); raft_exemple(X0 + 10); scaner_arc(X0 + 22); masa_laborator(X0 + 32); ecran_scan(X0 + 44)
