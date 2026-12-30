# Decorul sălilor Brain Gym, Balance Park, Precision Track și Shield Base (rulat în Blender,
# în DecorKit.blend, după kit_unelte și definițiile din decor_piese / decor_scanlab2).
# Câte o piesă centrală pe sală, care spune despre ce e sala, plus recuzită mică:
#   ReteaNeuronala, CreierHolo     Brain Gym (rețeaua de neuroni pe perete, creierul pe piedestal)
#   Balanta                        Balance Park (balanța dezechilibrată: 3 roșii contra 1 albastru)
#   PoartaStart, Con, Parapet      Precision Track (poarta de start cu semafor, recuzită de pistă)
#   ScutFirewall, PanouFirewall,   Shield Base (scutul cu lacăt, zidul de cărămizi luminoase,
#   SemnAvertizare                 semnul de avertizare)
# Materiale noi: St_Galben, St_Portocaliu, St_Negru și luminile semaforului (St_LumRosu,
# St_LumGalben, St_LumVerde, Neon în Roblox). „Accent” = culoarea sălii, pusă în Roblox.
import bpy, bmesh, math
from mathutils import Vector, Matrix

def bara(p, mat, a, b, gros=0.12, adanc=0.06):
    """O bară subțire între punctele a și b (3D), de secțiune gros × adanc."""
    a, b = Vector(a), Vector(b)
    d = b - a
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=(d.length, adanc, gros), verts=bm.verts)
    rot = d.to_track_quat("X", "Z").to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ rot, verts=bm.verts)
    return _obiect(p, mat, bm, mat)

# ---------------- Brain Gym ----------------
def retea_neuronala(x, y=60):
    """Panou de perete cu o rețea neuronală: 4 straturi de neuroni legați între ei.
    Spatele e la Y = 0 (lipit de perete), fața spre −Y."""
    p = piesa("ReteaNeuronala", (x, y, 0))
    L, H, Z0 = 14.0, 8.0, 3.5
    cutie(p, "Bleumarin", (-L/2 - 0.4, -0.5, Z0 - 0.4), (L/2 + 0.4, 0, Z0 + H + 0.4), tesire=0.12)
    cutie(p, "EcranFond", (-L/2, -0.55, Z0), (L/2, -0.5, Z0 + H))
    cutie(p, "Cyan", (-L/2 - 0.4, -0.56, Z0 - 0.4), (L/2 + 0.4, -0.5, Z0 - 0.22))
    straturi = [(-5.2, 3), (-1.8, 4), (1.8, 4), (5.2, 2)]
    noduri = []
    for sx, n in straturi:
        zs = [Z0 + H/2 + (k - (n - 1)/2) * 1.75 for k in range(n)]
        noduri.append([(sx, z) for z in zs])
    y0 = -0.62
    for i in range(len(noduri) - 1):
        for (ax, az) in noduri[i]:
            for (bx, bz) in noduri[i + 1]:
                bara(p, "Gri", (ax, y0, az), (bx, y0, bz), gros=0.06, adanc=0.04)
    for i, strat in enumerate(noduri):
        for k, (nx, nz) in enumerate(strat):
            mat = "Accent" if i == len(noduri) - 1 or (i + k) % 3 == 0 else "Cyan"
            sfera(p, mat, 0.42, (nx, y0 - 0.2, nz), sub=1)
    uneste(p)

def creier_holo(x, y=60):
    """Creier-hologramă pe un piedestal (centrul bazei)."""
    p = piesa("CreierHolo", (x, y, 0))
    cilindru(p, "Bleumarin", 2.4, 0, 0.9, laturi=10, r_sus=2.2)
    inel(p, "Cyan", 2.25, 0.62, laturi=10)
    cilindru(p, "Alb", 1.5, 0.9, 1.4, laturi=10, r_sus=1.2)
    cilindru(p, "Alb", 0.5, 1.4, 3.6, laturi=8, r_sus=0.4)
    cilindru(p, "Gri", 1.4, 3.6, 3.9, laturi=10, r_sus=1.6)
    inel(p, "Cyan", 1.6, 3.85, laturi=10)
    # creierul: două emisfere, cu „circumvoluțiuni” din sfere mici
    for s in (1, -1):
        sfera(p, "Accent", 1.25, (s * 0.72, 0, 5.6), sub=2, scara=(0.85, 1.35, 0.95))
        for k in range(5):
            a = k / 5 * math.pi
            sfera(p, "Accent", 0.45, (s * (0.95 + 0.35 * math.sin(a)), (k - 2) * 0.55, 6.35 - 0.15 * abs(k - 2)), sub=1)
    cilindru(p, "Accent", 0.28, 4.0, 4.9, laturi=6, r_sus=0.35)  # trunchiul
    # orbite de lumină în jurul creierului
    for k in range(6):
        a = k / 6 * math.tau
        sfera(p, "Cyan", 0.16, (math.cos(a) * 2.4, math.sin(a) * 2.4, 5.6 + 0.4 * math.sin(2 * a)), sub=1)
    uneste(p)

# ---------------- Balance Park ----------------
def balanta(x, y=60):
    """O balanță mare, dezechilibrată: trei sfere roșii într-un taler, una albastră în
    celălalt (exemplele dezechilibrate din sală). Centrul bazei."""
    p = piesa("Balanta", (x, y, 0))
    cutie(p, "Bleumarin", (-1.8, -1.8, 0), (1.8, 1.8, 0.7), tesire=0.15)
    cutie(p, "Accent", (-1.85, -1.85, 0.45), (1.85, 1.85, 0.6))
    cilindru(p, "Alb", 0.4, 0.7, 7.4, laturi=8, r_sus=0.3)
    sfera(p, "Gri", 0.55, (0, 0, 7.6), sub=1)
    ung = math.radians(9)  # înclinată spre talerul greu (stânga)
    capete = []
    for s in (-1, 1):
        cx, cz = s * 4.2 * math.cos(ung), 7.6 - s * 4.2 * math.sin(ung)
        capete.append((cx, cz))
    bara(p, "Gri", (capete[0][0], 0, capete[0][1]), (capete[1][0], 0, capete[1][1]), gros=0.35, adanc=0.35)
    for (cx, cz), mat, n in ((capete[0], "Rosu", 3), (capete[1], "Albastru", 1)):
        zt = cz - 3.2
        for a in (0, 2.1, 4.2):
            bara(p, "Gri", (cx, 0, cz), (cx + math.cos(a) * 1.2, math.sin(a) * 1.2, zt), gros=0.06, adanc=0.06)
        cilindru(p, "Alb", 1.35, zt - 0.25, zt, laturi=10, r_sus=1.45, centru=(cx, 0))
        cilindru(p, "Accent", 1.47, zt - 0.2, zt - 0.08, laturi=10, centru=(cx, 0))
        pozitii = [(-0.45, -0.3), (0.45, -0.3), (0, 0.4)][:n] if n > 1 else [(0, 0)]
        for (px, py) in pozitii:
            sfera(p, mat, 0.45, (cx + px, py, zt + 0.45), sub=2)
    uneste(p)

# ---------------- Precision Track ----------------
def poarta_start(x, y=60):
    """Poarta de start a pistei: stâlpi, banner în carouri și semafor. Centrul bazei;
    fața spre −Y."""
    p = piesa("PoartaStart", (x, y, 0))
    for s in (-1, 1):
        cutie(p, "Bleumarin", (s * 5.2 - 0.5, -0.5, 0), (s * 5.2 + 0.5, 0.5, 9.5), tesire=0.1)
        cutie(p, "Accent", (s * 5.2 - 0.52, -0.56, 1.0), (s * 5.2 + 0.52, -0.5, 8.5))
    cutie(p, "Bleumarin", (-5.8, -0.6, 9.5), (5.8, 0.6, 10.8), tesire=0.12)
    cutie(p, "Cyan", (-5.8, -0.66, 9.6), (5.8, -0.6, 9.75))
    # banner în carouri sub grindă
    n, lat, inalt = 12, 9.6 / 12, 0.75
    for r in range(2):
        for k in range(n):
            mat = "Alb" if (k + r) % 2 == 0 else "Negru"
            x0 = -4.8 + k * lat
            z0 = 8.0 + r * inalt
            cutie(p, mat, (x0, -0.15, z0), (x0 + lat, 0.15, z0 + inalt))
    # semaforul de deasupra
    cutie(p, "Negru", (-2.2, -0.45, 10.8), (2.2, 0.45, 12.2), tesire=0.1)
    for k, mat in enumerate(("LumRosu", "LumGalben", "LumVerde")):
        sfera(p, mat, 0.42, (-1.4 + k * 1.4, -0.5, 11.5), sub=1)
    uneste(p)

def con(x, y=60):
    p = piesa("ConPista", (x, y, 0))  # nu „Con”: CON e nume rezervat în Windows
    cutie(p, "Negru", (-0.7, -0.7, 0), (0.7, 0.7, 0.15))
    cilindru(p, "Portocaliu", 0.55, 0.15, 1.6, laturi=10, r_sus=0.08)
    cilindru(p, "Alb", 0.42, 0.65, 0.95, laturi=10, r_sus=0.33)
    uneste(p)

def parapet(x, y=60):
    """Parapet de pistă de 6 studs, cu dungi roșu–alb. Centrul bazei, lung pe X."""
    p = piesa("Parapet", (x, y, 0))
    for k in range(6):
        cutie(p, "Rosu" if k % 2 == 0 else "Alb", (-3 + k, -0.35, 0.2), (-2 + k, 0.35, 1.2))
    for s in (-1, 1):
        cutie(p, "Bleumarin", (s * 2.6 - 0.25, -0.5, 0), (s * 2.6 + 0.25, 0.5, 0.25))
    uneste(p)

# ---------------- Shield Base ----------------
def contur_scut(cx, cz, w, h):
    pts = []
    for i in range(9):  # partea de sus, ușor arcuită
        t = i / 8
        pts.append((cx - w/2 + t * w, cz + h/2 + 0.25 * math.sin(math.pi * t)))
    for i in range(1, 12):  # laturile coboară curbat spre vârf
        t = i / 12
        pts.append((cx + w/2 * (1 - t ** 1.7), cz + h/2 - t * h))
    for i in range(11, 0, -1):
        t = i / 12
        pts.append((cx - w/2 * (1 - t ** 1.7), cz + h/2 - t * h))
    return list(reversed(pts))

def scut_firewall(x, y=60):
    """Scutul mare de perete, cu lacăt în mijloc. Spatele la Y = 0, fața spre −Y."""
    p = piesa("ScutFirewall", (x, y, 0))
    cz = 8.0
    plan_poligon(p, "Accent", contur_scut(0, cz, 7.4, 8.4), -0.0, gros=0.3)
    plan_poligon(p, "Bleumarin", contur_scut(0, cz + 0.15, 6.4, 7.4), -0.3, gros=0.25)
    plan_poligon(p, "Cyan", contur_scut(0, cz + 0.2, 5.8, 6.8), -0.55, gros=0.05)
    plan_poligon(p, "Bleumarin", contur_scut(0, cz + 0.25, 5.5, 6.5), -0.6, gros=0.05)
    # lacătul
    cutie(p, "Alb", (-1.4, -1.0, cz - 1.9), (1.4, -0.6, cz + 0.3), tesire=0.15)
    for (a, b) in (((-0.95, cz + 0.3), (-0.95, cz + 1.4)), ((0.95, cz + 0.3), (0.95, cz + 1.4))):
        bara(p, "Gri", (a[0], -0.8, a[1]), (b[0], -0.8, b[1]), gros=0.35, adanc=0.35)
    for k in range(7):
        a0, a1 = math.pi * k / 7, math.pi * (k + 1) / 7
        bara(p, "Gri", (0.95 * math.cos(a0), -0.8, cz + 1.4 + 0.95 * math.sin(a0)),
             (0.95 * math.cos(a1), -0.8, cz + 1.4 + 0.95 * math.sin(a1)), gros=0.35, adanc=0.35)
    sfera(p, "Bleumarin", 0.3, (0, -1.05, cz - 0.55), sub=1)
    cutie(p, "Bleumarin", (-0.12, -1.06, cz - 1.4), (0.12, -0.98, cz - 0.6))
    uneste(p)

def panou_firewall(x, y=60):
    """Zid de cărămizi luminoase (firewall), 10 × 5, pe perete. Fața spre −Y."""
    p = piesa("PanouFirewall", (x, y, 0))
    cutie(p, "Gri", (-5.4, -0.3, 2.6), (5.4, 0, 8.4), tesire=0.1)
    rand = 0
    for r in range(5):
        z0 = 3.0 + r * 1.05
        off = 0.0 if r % 2 == 0 else 0.6
        x0 = -5.0 + off
        k = 0
        while x0 < 5.0 - 0.3:
            x1 = min(x0 + 1.15, 5.0)
            mat = "Accent" if (k * 3 + r * 5) % 7 in (0, 3) else "Bleumarin"
            cutie(p, mat, (x0 + 0.06, -0.55, z0 + 0.06), (x1 - 0.06, -0.3, z0 + 0.99))
            x0 = x1
            k += 1
    uneste(p)

def semn_avertizare(x, y=60):
    """Semn triunghiular de avertizare „!”, pe un stâlp. Centrul bazei, fața spre −Y."""
    p = piesa("SemnAvertizare", (x, y, 0))
    cutie(p, "Bleumarin", (-0.6, -0.6, 0), (0.6, 0.6, 0.3), tesire=0.08)
    cilindru(p, "Gri", 0.12, 0.3, 4.2, laturi=6)
    h = 2.6
    plan_poligon(p, "Negru", [(-1.65, 3.6), (1.65, 3.6), (0, 3.6 + h)], -0.15, gros=0.12)
    plan_poligon(p, "Galben", [(-1.35, 3.78), (1.35, 3.78), (0, 3.78 + h - 0.5)], -0.27, gros=0.05)
    cutie(p, "Negru", (-0.13, -0.33, 4.6), (0.13, -0.3, 5.5))
    cutie(p, "Negru", (-0.13, -0.33, 4.1), (0.13, -0.3, 4.36))
    uneste(p)

def panou_eticheta(x, y=60):
    """Panou de perete pentru etichete („PROBE”, „DATE · SERVERE”): placă teșită cu o
    bandă în culoarea sălii în stânga și o linie de neon jos. Textul se pune în Roblox,
    pe față. Spatele la Y = 0, fața spre −Y; originea jos la mijloc. Se poate lungi pe X."""
    p = piesa("PanouEticheta", (x, y, 0))
    L, H = 7.0, 1.8
    cutie(p, "Bleumarin", (-L/2, -0.3, 0), (L/2, 0, H), tesire=0.12)
    cutie(p, "Accent", (-L/2 + 0.15, -0.36, 0.2), (-L/2 + 0.4, -0.3, H - 0.2))
    cutie(p, "Cyan", (-L/2 + 0.6, -0.34, 0.12), (L/2 - 0.3, -0.3, 0.2))
    cutie(p, "Gri", (-L/2 - 0.1, -0.1, H * 0.35), (-L/2, 0, H * 0.65))
    cutie(p, "Gri", (L/2, -0.1, H * 0.35), (L/2 + 0.1, 0, H * 0.65))
    uneste(p)

# ---------------- piesele de joc din Balance Park ----------------
def inel_inclinat(p, mat, r, centru, inclinare, gros=0.14, seg=20, rotire=0.0):
    """Un inel subțire (orbită) din bare scurte, înclinat cu „inclinare” grade."""
    rot = Matrix.Rotation(math.radians(rotire), 3, "Z") @ Matrix.Rotation(math.radians(inclinare), 3, "X")
    pts = [Vector(centru) + rot @ Vector((math.cos(i / seg * math.tau) * r, math.sin(i / seg * math.tau) * r, 0)) for i in range(seg)]
    for i in range(seg):
        bara(p, mat, pts[i], pts[(i + 1) % seg], gros=gros, adanc=gros)

def turn_paza(x, y=60):
    """Turnul de pază: soclu octogonal, corp care se îngustează, iar sus un leagăn cu
    trei gheare care țin lentila (bila „Cap” din joc, centrul ei la 8 studs).
    Originea: jos la mijloc."""
    p = piesa("TurnPaza", (x, y, 0))
    cilindru(p, "Bleumarin", 2.7, 0, 0.7, laturi=8, r_sus=2.5)
    cilindru(p, "Accent", 2.56, 0.48, 0.62, laturi=8)
    cilindru(p, "Gri", 1.9, 0.7, 1.1, laturi=8, r_sus=1.6)
    cilindru(p, "Alb", 1.35, 1.1, 5.6, laturi=8, r_sus=0.95)
    for z in (2.4, 4.1):
        cilindru(p, "Gri", 1.3 - (z - 1.1) * 0.088 + 0.08, z, z + 0.25, laturi=8)
    for k in range(4):  # dungi de lumină pe corp
        a = k / 4 * math.tau + math.pi / 8
        bara(p, "Accent", (math.cos(a) * 1.3, math.sin(a) * 1.3, 1.5), (math.cos(a) * 1.0, math.sin(a) * 1.0, 5.2), gros=0.12, adanc=0.12)
    cilindru(p, "Bleumarin", 1.2, 5.6, 6.3, laturi=8, r_sus=1.5)
    cilindru(p, "Gri", 1.55, 6.3, 6.55, laturi=8)
    for k in range(3):  # ghearele din jurul lentilei
        a = k / 3 * math.tau
        c, s = math.cos(a), math.sin(a)
        bara(p, "Gri", (c * 1.3, s * 1.3, 6.5), (c * 1.75, s * 1.75, 7.6), gros=0.32, adanc=0.32)
        bara(p, "Gri", (c * 1.75, s * 1.75, 7.6), (c * 1.35, s * 1.35, 8.9), gros=0.28, adanc=0.28)
        sfera(p, "Accent", 0.16, (c * 1.36, s * 1.36, 8.95), sub=1)
    uneste(p)

def reactor_nucleu(x, y=60):
    """Nucleul de apărat: o bază octogonală, patru piloni curbați spre miez și două
    orbite înclinate în jurul lui (sfera „Punct” din joc, centrul ei la 4.9 studs).
    Originea: jos la mijloc."""
    p = piesa("ReactorNucleu", (x, y, 0))
    cilindru(p, "Bleumarin", 4.3, 0, 0.6, laturi=8, r_sus=4.1)
    cilindru(p, "Accent", 4.15, 0.42, 0.54, laturi=8)
    cilindru(p, "Gri", 3.5, 0.6, 1.0, laturi=8, r_sus=3.2)
    cilindru(p, "Alb", 2.6, 1.0, 2.5, laturi=8, r_sus=2.0)
    cilindru(p, "Accent", 2.05, 2.5, 2.65, laturi=8)
    for k in range(4):
        a = k / 4 * math.tau + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        pts = [(3.3, 1.0), (3.6, 3.2), (3.3, 5.6), (2.5, 7.2)]
        for i in range(3):
            r0, z0 = pts[i]; r1, z1 = pts[i + 1]
            bara(p, "Alb", (c * r0, s * r0, z0), (c * r1, s * r1, z1), gros=0.45, adanc=0.45)
        sfera(p, "Accent", 0.22, (c * 2.5, s * 2.5, 7.25), sub=1)
    inel_inclinat(p, "Gri", 3.0, (0, 0, 4.9), 62, gros=0.16, rotire=20)
    inel_inclinat(p, "Gri", 3.0, (0, 0, 4.9), -62, gros=0.16, rotire=20)
    uneste(p)

def poarta_portal(x, y=60):
    """Poarta din care ies inamicii: doi piloni, o grindă, o ramă de lumină și un câmp
    de energie semitransparent. Lățime interioară 6, înălțime 6.4; fața spre −Y.
    Originea: jos la mijloc."""
    p = piesa("PoartaPortal", (x, y, 0))
    for s in (-1, 1):
        cutie(p, "Bleumarin", (s * 3.6 - 0.7, -0.8, 0), (s * 3.6 + 0.7, 0.8, 7.4), tesire=0.12)
        cutie(p, "Accent", (s * 3.6 - 0.18, -0.86, 0.8), (s * 3.6 + 0.18, -0.8, 6.6))
        cutie(p, "Gri", (s * 3.6 - 0.85, -0.95, 0), (s * 3.6 + 0.85, 0.95, 0.5), tesire=0.08)
    cutie(p, "Bleumarin", (-4.3, -0.8, 7.0), (4.3, 0.8, 8.2), tesire=0.12)
    cutie(p, "Accent", (-3.0, -0.86, 7.45), (3.0, -0.8, 7.75))
    # rama de lumină din interior și câmpul de energie
    cutie(p, "Accent", (-2.95, -0.15, 0.3), (-2.75, 0.15, 6.7))
    cutie(p, "Accent", (2.75, -0.15, 0.3), (2.95, 0.15, 6.7))
    cutie(p, "Accent", (-2.95, -0.15, 6.5), (2.95, 0.15, 6.7))
    cutie(p, "Camp", (-2.75, -0.05, 0.3), (2.75, 0.05, 6.5))
    cutie(p, "Gri", (-3.0, -1.0, 0), (3.0, 1.0, 0.3), tesire=0.08)
    uneste(p)

def inamic(x, y=60):
    """Inamicul din Balance Park: o dronă mică, rotunjită, care plutește. Corpul („Rosu”
    aici) devine piesa „Culoare” în Roblox și se recolorează după tipul inamicului.
    Viziera și ochii sunt în față (−Y). Originea: centrul corpului."""
    p = piesa("Inamic", (x, y, 0))
    sfera(p, "Rosu", 1.0, (0, 0, 0), sub=2, scara=(1.05, 0.95, 0.82))
    sfera(p, "EcranFond", 0.62, (0, -0.62, 0.12), sub=2, scara=(1.15, 0.55, 0.62))
    for s in (-1, 1):
        sfera(p, "Ochi", 0.15, (s * 0.27, -0.95, 0.16), sub=1, scara=(1, 0.5, 1.25))
        # aripioarele
        bara(p, "Bleumarin", (s * 0.95, 0.1, 0.05), (s * 1.42, 0.35, -0.12), gros=0.16, adanc=0.55)
    cilindru(p, "Gri", 0.05, 0.7, 1.32, laturi=6)
    sfera(p, "Ochi", 0.11, (0, 0, 1.36), sub=1)
    # propulsorul de dedesubt
    cilindru(p, "Gri", 0.42, -0.98, -0.72, laturi=10, r_sus=0.55)
    cilindru(p, "Ochi", 0.3, -1.04, -0.98, laturi=10)
    uneste(p)
cutie_ = cutie

# ---------------- ascunzătorile din Brain Gym ----------------
# Corpul („Rosu” aici) devine piesa „Culoare” în Roblox și ia culoarea din nivel.
def butoi(x, y=60):
    """Butoi bombat, cu două cercuri metalice și capac cu dop. Înalt 6.3, r 2.3."""
    p = piesa("Butoi", (x, y, 0))
    profil = [(0.0, 2.0), (0.5, 2.15), (1.6, 2.3), (3.15, 2.38), (4.7, 2.3), (5.8, 2.15), (6.2, 2.0)]
    for (z0, r0), (z1, r1) in zip(profil, profil[1:]):
        cilindru(p, "Rosu", r0, z0, z1, laturi=16, r_sus=r1)
    for z in (1.25, 4.95):
        cilindru(p, "Bleumarin", 2.36, z, z + 0.35, laturi=16, r_sus=2.37)
    cilindru(p, "Gri", 2.05, 6.2, 6.35, laturi=16)
    cilindru(p, "Bleumarin", 1.75, 6.35, 6.38, laturi=16)
    cilindru(p, "Gri", 0.32, 6.35, 6.55, laturi=8, centru=(0.9, 0.6))
    uneste(p)

def cutie_ascunzatoare(x, y=60):
    """Ladă cu ramă metalică pe muchii și chingi în cruce. Latura 5.7."""
    p = piesa("CutieAscunzatoare", (x, y, 0))
    L, H = 5.7, 5.5
    ns_cutie = globals()["cutie"] if False else None
    cutie_(p, "Rosu", (-L/2 + 0.15, -L/2 + 0.15, 0.1), (L/2 - 0.15, L/2 - 0.15, H - 0.1), tesire=0.1)
    g = 0.35
    for sx in (-1, 1):
        for sy in (-1, 1):
            cutie_(p, "Bleumarin", (sx * L/2 - g/2 - (g/2 if sx > 0 else -g/2) * 0, sy * L/2 - g/2, 0), (sx * L/2 + g/2, sy * L/2 + g/2, H))
    for z in (0, H - g):
        for s in (-1, 1):
            cutie_(p, "Bleumarin", (-L/2, s * L/2 - g/2, z), (L/2, s * L/2 + g/2, z + g))
            cutie_(p, "Bleumarin", (s * L/2 - g/2, -L/2, z), (s * L/2 + g/2, L/2, z + g))
    for s in (-1, 1):  # chingi în cruce pe două fețe
        bara(p, "Gri", (-L/2 + 0.3, s * (L/2 + 0.05), 0.4), (L/2 - 0.3, s * (L/2 + 0.05), H - 0.4), gros=0.3, adanc=0.08)
        bara(p, "Gri", (s * (L/2 + 0.05), -L/2 + 0.3, 0.4), (s * (L/2 + 0.05), L/2 - 0.3, H - 0.4), gros=0.3, adanc=0.08)
    uneste(p)

def tufa(x, y=60):
    """Tufă rotunjită din mai multe sfere netede. Cam 7 × 6 × 5."""
    p = piesa("Tufa", (x, y, 0))
    for (cx, cy, cz, r) in ((0, 0, 2.4, 2.4), (1.8, 0.6, 1.8, 1.9), (-1.7, -0.5, 1.7, 1.8), (0.3, 0.3, 4.2, 1.6),
                            (1.1, -1.0, 3.2, 1.3), (-0.9, 1.1, 3.4, 1.3), (2.6, -0.4, 1.1, 1.0), (-2.6, 0.5, 1.0, 1.0)):
        sfera(p, "Rosu", r, (cx, cy, cz), sub=2)
    uneste(p)

# ---------------- scena din Shield Base ----------------
def zid_firewall(x, y=60):
    """Zidul cu poartă: două segmente cu cărămizi luminoase pe ambele fețe, stâlpi la
    poartă și o grindă deasupra. Lung pe X (17), gros 1.6; poarta are 5 lățime și 3.7
    înălțime. Originea: jos, la mijlocul porții."""
    p = piesa("ZidFirewall", (x, y, 0))
    for s in (-1, 1):
        x0, x1 = sorted((s * 3.3, s * 8.6))
        cutie_(p, "Bleumarin", (x0, -0.85, 0), (x1, 0.85, 0.6), tesire=0.08)
        cutie_(p, "Alb", (x0 + 0.1, -0.7, 0.6), (x1 - 0.1, 0.7, 4.4), tesire=0.08)
        cutie_(p, "Gri", (x0, -0.85, 4.4), (x1, 0.85, 4.8), tesire=0.08)
        for fata in (-1, 1):
            for r in range(3):
                z0 = 1.0 + r * 1.1
                off = 0.0 if r % 2 == 0 else 0.6
                xx = x0 + 0.35 + off
                k = 0
                while xx + 0.9 < x1 - 0.2:
                    mat = "Accent" if (k + r) % 3 == 0 else "Bleumarin"
                    yy = fata * 0.72
                    cutie_(p, mat, (xx, min(yy, yy + fata * 0.06), z0), (xx + 1.0, max(yy, yy + fata * 0.06), z0 + 0.8))
                    xx += 1.2
                    k += 1
    for s in (-1, 1):  # stâlpii porții
        cutie_(p, "Gri", (s * 3.3 - 0.4, -1.0, 0), (s * 3.3 + 0.4, 1.0, 5.4), tesire=0.1)
        cutie_(p, "Accent", (s * 2.85 - 0.06, -1.02, 0.4), (s * 2.85 + 0.06, 1.02, 4.0))
    cutie_(p, "Bleumarin", (-3.7, -1.0, 4.0), (3.7, 1.0, 5.0), tesire=0.1)
    cutie_(p, "Accent", (-2.9, -1.04, 4.35), (2.9, 1.04, 4.55))
    uneste(p)

def banda_rulanta(x, y=60):
    """Banda pe care vin mesajele: 19 lungă (pe X), 4 lată, cu suprafața la 1.0.
    Cadru, role la capete, picioare și dungi de lumină pe margini. Originea: jos, la mijloc."""
    p = piesa("BandaRulanta", (x, y, 0))
    cutie_(p, "EcranFond", (-9.3, -1.6, 0.75), (9.3, 1.6, 1.0))
    for s in (-1, 1):
        cutie_(p, "Bleumarin", (-9.5, s * 1.6 - (0.4 if s > 0 else 0) + (0 if s > 0 else -0.4) + 0.4 * (1 if s > 0 else 1) - 0.4, 0.3), (9.5, s * 1.6 + (0.4 if s > 0 else 0), 1.15), tesire=0.06) if False else None
        y0, y1 = sorted((s * 1.6, s * 2.0))
        cutie_(p, "Bleumarin", (-9.5, y0, 0.3), (9.5, y1, 1.15), tesire=0.06)
        cutie_(p, "Accent", (-9.3, (y0 + y1) / 2 - 0.06, 1.15), (9.3, (y0 + y1) / 2 + 0.06, 1.2))
        for xx in (-8.5, -3, 3, 8.5):
            cutie_(p, "Gri", (xx - 0.25, y0, 0), (xx + 0.25, y1, 0.3))
    for xx in (-9.3, 9.3):  # rolele de la capete
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=0.42, radius2=0.42, depth=3.2)
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(90), 3, "X"))
        bmesh.ops.translate(bm, vec=(xx, 0, 0.6), verts=bm.verts)
        _obiect(p, "Gri", bm, "Gri")
    for k in range(18):  # nervurile benzii
        xx = -8.5 + k * 1.0
        cutie_(p, "Bleumarin", (xx, -1.5, 1.0), (xx + 0.12, 1.5, 1.03))
    uneste(p)

def cos_blocat(x, y=60):
    """Coșul în care cad mesajele oprite: 4 × 4, pereți teșiți, margine roșie (Nu).
    Originea: jos, la mijloc."""
    p = piesa("CosBlocat", (x, y, 0))
    cutie_(p, "Bleumarin", (-2.1, -2.1, 0), (2.1, 2.1, 0.35), tesire=0.08)
    for s in (-1, 1):
        y0, y1 = sorted((s * 1.8, s * 2.1))
        cutie_(p, "Gri", (-2.1, y0, 0.35), (2.1, y1, 1.8), tesire=0.05)
        cutie_(p, "Gri", (y0, -1.8, 0.35), (y1, 1.8, 1.8), tesire=0.05)
        cutie_(p, "Nu", (-2.15, y0 - 0.02, 1.8), (2.15, y1 + 0.02, 1.95))
        cutie_(p, "Nu", (y0 - 0.02, -2.15, 1.8), (y1 + 0.02, 2.15, 1.95))
    cutie_(p, "EcranFond", (-1.8, -1.8, 0.35), (1.8, 1.8, 0.4))
    uneste(p)

# ---------------- Arena ----------------
def pupitru_duel(x, y=60):
    """Pupitrul unui jucător din Arenă: soclu octogonal, corp cu blat înclinat spre jucător
    și patru butoane colorate (ca la Kahoot). Jucătorul stă la −Y; spatele (+Y) are un
    panou mare pentru numele jucătorului (text pus în Roblox). Originea: jos la mijloc."""
    p = piesa("PupitruDuel", (x, y, 0))
    cilindru(p, "Bleumarin", 3.3, 0, 0.45, laturi=8, r_sus=3.15)
    cilindru(p, "Accent", 3.2, 0.3, 0.4, laturi=8)
    cilindru(p, "Gri", 2.6, 0.45, 0.6, laturi=8)
    # corpul: mai îngust jos, lat sus
    prisma(p, "Alb", [(-1.9, -1.0), (1.9, -1.0), (1.9, 1.0), (-1.9, 1.0)], 0.6, 3.0)
    cutie(p, "Accent", (-1.95, -1.05, 2.55), (1.95, 1.05, 2.7))
    # blatul înclinat: mai jos spre jucător (−Y), mai sus în spate
    pts = [(-2.3, -1.4), (2.3, -1.4), (2.3, 1.3), (-2.3, 1.3)]
    blat = prisma(p, "Bleumarin", pts, 3.0, 3.25)
    blat.data.transform(Matrix.Translation((0, 0, 3.1)) @ Matrix.Rotation(math.radians(14), 4, "X") @ Matrix.Translation((0, 0, -3.1)))
    for i, (mat, bx) in enumerate((("BtnRosu", -1.5), ("BtnAlbastru", -0.5), ("BtnGalben", 0.5), ("BtnVerde", 1.5))):
        b = cilindru(p, mat, 0.38, 3.25, 3.45, laturi=12, centru=(bx, -0.2))
        b.data.transform(Matrix.Translation((0, 0, 3.1)) @ Matrix.Rotation(math.radians(14), 4, "X") @ Matrix.Translation((0, 0, -3.1)))
        r = cilindru(p, "Gri", 0.46, 3.22, 3.3, laturi=12, centru=(bx, -0.2))
        r.data.transform(Matrix.Translation((0, 0, 3.1)) @ Matrix.Rotation(math.radians(14), 4, "X") @ Matrix.Translation((0, 0, -3.1)))
    # panoul din spate, pentru numele jucătorului
    cutie(p, "EcranFond", (-1.7, 1.0, 0.9), (1.7, 1.08, 2.4))
    uneste(p)

def ecran_arena(x, y=60):
    """Ecranul mare al Arenei: doi stâlpi, o grindă cu spoturi și ecranul (16 × 9) între
    ei. Fața spre −Y; conținutul ecranului se pune în Roblox. Originea: jos la mijloc."""
    p = piesa("EcranArena", (x, y, 0))
    L, H, Z0 = 16.0, 9.0, 2.2
    for s in (-1, 1):
        cutie(p, "Bleumarin", (s * (L/2 + 0.9) - 0.6, -0.7, 0), (s * (L/2 + 0.9) + 0.6, 0.7, Z0 + H + 1.6), tesire=0.1)
        cutie(p, "Accent", (s * (L/2 + 0.9) - 0.15, -0.76, 0.6), (s * (L/2 + 0.9) + 0.15, -0.7, Z0 + H + 1.0))
        cutie(p, "Gri", (s * (L/2 + 0.9) - 0.9, -1.0, 0), (s * (L/2 + 0.9) + 0.9, 1.0, 0.4), tesire=0.06)
    cutie(p, "Bleumarin", (-L/2 - 1.5, -0.7, Z0 + H + 0.6), (L/2 + 1.5, 0.7, Z0 + H + 1.6), tesire=0.1)
    cutie(p, "Accent", (-L/2, -0.76, Z0 + H + 0.95), (L/2, -0.7, Z0 + H + 1.15))
    for k in range(5):  # spoturile de pe grindă
        sx = -L/2 + 1.5 + k * (L - 3) / 4
        cilindru(p, "Gri", 0.35, Z0 + H + 0.1, Z0 + H + 0.6, laturi=8, centru=(sx, -0.9))
    cutie(p, "Gri", (-L/2 - 0.35, -0.5, Z0 - 0.35), (L/2 + 0.35, 0.3, Z0 + H + 0.35), tesire=0.08)
    cutie(p, "EcranFond", (-L/2, -0.56, Z0), (L/2, -0.5, Z0 + H))
    uneste(p)
