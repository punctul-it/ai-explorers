# Piesele de decor ale Stației Neuron (rulat în Blender, în DecorKit.blend, după kit_unelte).
# Aceleași reguli ca la kit: 1 unitate = 1 stud, Z în sus, câte un obiect pe material,
# originea jos (la plante, bănci, console: centrul bazei; la luminator: colțul grilei).
# Rulare: exec(textul kit_unelte) într-un dicționar `ns`, apoi exec(acest fișier, ns).
import bpy, bmesh, math, random
from mathutils import Vector, Matrix

random.seed(11)

def _bm_obiect(parinte, nume, bm, mat):
    return _obiect(parinte, nume, bm, mat)

def cilindru(parinte, mat, r, z0, z1, laturi=8, centru=(0, 0), r_sus=None, nume=None):
    """Cilindru (sau trunchi de con) cu „laturi” fețe, între z0 și z1."""
    r_sus = r if r_sus is None else r_sus
    bm = bmesh.new()
    jos, sus = [], []
    for i in range(laturi):
        a = i / laturi * math.tau
        jos.append(bm.verts.new((centru[0] + math.cos(a) * r, centru[1] + math.sin(a) * r, z0)))
        sus.append(bm.verts.new((centru[0] + math.cos(a) * r_sus, centru[1] + math.sin(a) * r_sus, z1)))
    bm.faces.new(list(reversed(jos)))
    bm.faces.new(sus)
    for i in range(laturi):
        bm.faces.new((jos[i], jos[(i + 1) % laturi], sus[(i + 1) % laturi], sus[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obiect(parinte, nume or mat, bm, mat)

def inel(parinte, mat, r, z, gros=0.12, inalt=0.16, laturi=8):
    """Inel subțire (dunga de neon de pe ghiveci), ca un cilindru gol."""
    bm = bmesh.new()
    pts = []
    for (rr, zz) in ((r, z), (r + gros, z), (r + gros, z + inalt), (r, z + inalt)):
        pts.append([bm.verts.new((math.cos(i / laturi * math.tau) * rr, math.sin(i / laturi * math.tau) * rr, zz)) for i in range(laturi)])
    for k in range(4):
        a, b = pts[k], pts[(k + 1) % 4]
        for i in range(laturi):
            bm.faces.new((a[i], a[(i + 1) % laturi], b[(i + 1) % laturi], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obiect(parinte, mat, bm, mat)

def sfera(parinte, mat, r, centru, sub=2, scara=(1, 1, 1), nume=None):
    """Icosferă low-poly (sub=1: 80 triunghiuri, sub=2: 320)."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    bmesh.ops.scale(bm, vec=scara, verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector(centru), verts=bm.verts)
    o = _obiect(parinte, nume or mat, bm, mat)
    for p in o.data.polygons:
        p.use_smooth = True
    return o

def frunza(parinte, mat, baza, unghi, inclinare, lung=3.2, lat=0.75, seg=6, cadere=1.2, scara=1.0):
    """O frunză lată, ascuțită la vârf, care urcă și apoi cade (6 segmente, ~22 triunghiuri)."""
    bm = bmesh.new()
    rand_vechi = None
    for i in range(seg + 1):
        t = i / seg
        w = lat * math.sin(math.pi * min(t * 1.15, 1)) * (1 - 0.15 * t)
        x, z = t * lung, -cadere * t * t
        nerv = 0.12 * math.sin(math.pi * t)
        rand = [bm.verts.new((x, 0, z))] if i == seg else [bm.verts.new((x, -w, z - nerv)), bm.verts.new((x, 0, z)), bm.verts.new((x, w, z - nerv))]
        if rand_vechi:
            if len(rand) == 3:
                bm.faces.new((rand_vechi[0], rand_vechi[1], rand[1], rand[0]))
                bm.faces.new((rand_vechi[1], rand_vechi[2], rand[2], rand[1]))
            else:
                bm.faces.new((rand_vechi[0], rand_vechi[1], rand[0]))
                bm.faces.new((rand_vechi[1], rand_vechi[2], rand[0]))
        rand_vechi = rand
    m = Matrix.Translation(Vector(baza)) @ Matrix.Rotation(unghi, 4, "Z") @ Matrix.Rotation(inclinare, 4, "Y") @ Matrix.Scale(scara, 4)
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    o = _obiect(parinte, mat, bm, mat)
    for p in o.data.polygons:
        p.use_smooth = True
    return o

def tulpina(parinte, mat, p0, p1, r=0.07, laturi=5):
    """Tulpină subțire, ușor curbată (3 segmente)."""
    p0, p1 = Vector(p0), Vector(p1)
    mij = (p0 + p1) / 2 + Vector((0, 0, 0.3))
    puncte = [p0, p0.lerp(mij, 0.7), mij.lerp(p1, 0.5), p1]
    bm = bmesh.new()
    inele = []
    for k, c in enumerate(puncte):
        d = (puncte[min(k + 1, 3)] - puncte[max(k - 1, 0)]).normalized()
        u = d.orthogonal().normalized(); v = d.cross(u)
        inele.append([bm.verts.new(c + (u * math.cos(i / laturi * math.tau) + v * math.sin(i / laturi * math.tau)) * r) for i in range(laturi)])
    for a, b in zip(inele, inele[1:]):
        for i in range(laturi):
            bm.faces.new((a[i], a[(i + 1) % laturi], b[(i + 1) % laturi], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obiect(parinte, mat, bm, mat)

# ---------------- ghiveciul (comun tuturor plantelor) ----------------
INALT_GHIVECI = 2.2

def ghiveci(p):
    cilindru(p, "Alb", 1.6, 0, INALT_GHIVECI, laturi=8, r_sus=1.7)
    inel(p, "Cyan", 1.66, INALT_GHIVECI * 0.72)
    cilindru(p, "Pamant", 1.55, INALT_GHIVECI - 0.25, INALT_GHIVECI - 0.05, laturi=8)
    cilindru(p, "Bleumarin", 1.45, 0, 0.12, laturi=8, r_sus=1.6)  # soclu închis jos

def planta_palmier(x):
    p = piesa("PlantaPalmier", (x, 0, 0))
    ghiveci(p)
    z = INALT_GHIVECI - 0.1
    for i in range(3):  # trunchi în trei bucăți, puțin strâmb
        cilindru(p, "Trunchi", 0.32 - i * 0.05, z + i * 1.0, z + (i + 1) * 1.0 + 0.05, laturi=7, centru=(i * 0.08, 0), r_sus=0.3 - i * 0.05)
    varf = (0.24, 0, z + 3.0)
    for k in range(11):
        a = k / 11 * math.tau + random.uniform(-0.15, 0.15)
        frunza(p, random.choice(("Frunza", "Frunza2")), varf, a, math.radians(random.uniform(-50, -25)),
               lung=random.uniform(3.4, 4.6), lat=random.uniform(0.75, 1.0), cadere=random.uniform(1.2, 2.0))
    uneste(p)

def planta_extraterestra(x):
    p = piesa("PlantaExtraterestra", (x, 0, 0))
    ghiveci(p)
    z = INALT_GHIVECI - 0.05
    for k in range(9):
        a = k / 9 * math.tau + random.uniform(-0.3, 0.3)
        h, r = random.uniform(1.6, 3.8), random.uniform(0.35, 1.0)
        varf = (math.cos(a) * r, math.sin(a) * r, z + h)
        tulpina(p, "Bleumarin", (0, 0, z), varf)
        # bulbii: jumătate cyan, jumătate în culoarea accent (mov în Roblox)
        sfera(p, "Cyan" if k % 2 else "Accent", random.uniform(0.24, 0.4), varf, sub=1)
    for k in range(7):
        frunza(p, "Frunza" if k % 2 else "Frunza2", (0, 0, z), k / 7 * math.tau + 0.2, math.radians(-20), lung=2.2, lat=0.7, cadere=0.8)
    uneste(p)

def planta_copacel(x):
    p = piesa("PlantaCopacel", (x, 0, 0))
    ghiveci(p)
    z = INALT_GHIVECI - 0.1
    cilindru(p, "Trunchi", 0.22, z, z + 2.6, laturi=7, r_sus=0.16)
    sfera(p, "Frunza2", 1.5, (0, 0, z + 3.2), sub=3)
    sfera(p, "Frunza", 0.95, (0.75, 0.3, z + 2.6), sub=2)
    sfera(p, "Frunza2", 0.9, (-0.6, -0.4, z + 3.95), sub=2)
    uneste(p)

# ---------------- bancă, consolă, lăzi ----------------
def banca(x):
    """Bancă dreaptă de 7 lungime, cu șezut alb rotunjit, picioare închise și lumină dedesubt."""
    p = piesa("Banca", (x, 0, 0))
    cutie(p, "Alb", (-3.5, -1.3, 0.85), (3.5, 1.3, 1.25), tesire=0.18)
    cutie(p, "Alb", (-3.5, 0.95, 1.25), (3.5, 1.3, 2.6), tesire=0.12)  # spătar
    for sx in (-2.6, 2.6):
        cutie(p, "Bleumarin", (sx - 0.4, -1.0, 0), (sx + 0.4, 1.0, 0.85), tesire=0.08)
    cutie(p, "Cyan", (-3.2, -1.05, 0.05), (3.2, 0.9, 0.12))
    uneste(p)

def consola(x):
    """Consolă de informații: corp gri, pupitru înclinat cu ecran, dungă de lumină în față."""
    p = piesa("Consola", (x, 0, 0))
    cutie(p, "Gri", (-1.6, -0.7, 0), (1.6, 0.7, 3.0), tesire=0.12)
    # pupitrul: prismă înclinată spre față (-Y)
    pup = prisma(p, "Bleumarin", [(-1.75, -1.3), (1.75, -1.3), (1.75, 0.8), (-1.75, 0.8)], 3.0, 3.3)
    pup.data.transform(Matrix.Translation((0, 0, 3.15)) @ Matrix.Rotation(math.radians(-28), 4, "X") @ Matrix.Translation((0, 0, -3.15)))
    ecran = cutie(p, "Accent", (-1.45, -1.05, 3.3), (1.45, 0.55, 3.34))
    ecran.data.transform(Matrix.Translation((0, 0, 3.15)) @ Matrix.Rotation(math.radians(-28), 4, "X") @ Matrix.Translation((0, 0, -3.15)))
    cutie(p, "Cyan", (-1.3, -0.74, 1.3), (1.3, -0.7, 1.45))
    uneste(p)

def lada(x, latura=2.0, nume="Lada"):
    """Ladă de marfă teșită, cu o dungă de lumină pe două fețe."""
    p = piesa(nume, (x, 0, 0))
    s = latura / 2
    cutie(p, "Gri", (-s, -s, 0), (s, s, latura), tesire=latura * 0.07)
    cutie(p, "Bleumarin", (-s * 1.02, -s * 0.3, latura * 0.15), (s * 1.02, s * 0.3, latura * 0.85))
    cutie(p, "Cyan", (-s * 0.75, -s - 0.02, latura * 0.45), (s * 0.75, -s + 0.02, latura * 0.55))
    cutie(p, "Cyan", (-s * 0.75, s - 0.02, latura * 0.45), (s * 0.75, s + 0.02, latura * 0.55))
    uneste(p)

# ---------------- drum pe podea, luminator, asteroizi ----------------
def drum(x):
    """Bucată de drum de 16 lungime (pe Y) și 4 lățime, centrată pe X: placă în culoarea zonei
    (St_Zona, închisă), două linii de lumină pe margini și săgeți spre capătul +Y (St_Accent)."""
    p = piesa("Drum", (x, 0, 0))
    cutie(p, "Zona", (-2, 0, 0), (2, 16, 0.06))
    for sx in (-1.85, 1.6):
        cutie(p, "Accent", (sx, 0, 0.06), (sx + 0.25, 16, 0.1))
    for k in range(3):
        y = 2.5 + k * 5.3
        # săgeată „^”: două brațe, vârful spre +Y
        for semn in (-1, 1):
            puncte = [(0, y + 1.0), (semn * 1.1, y - 0.1), (semn * 1.1, y - 0.55), (0, y + 0.55)]
            if semn > 0:
                puncte.reverse()
            prisma(p, "Accent", puncte, 0.06, 0.1)
    uneste(p)

def luminator(x):
    """Luminator de 16×16 pentru acoperiș: ramă închisă, geam pe laturi și deasupra, grinzi în cruce
    și o dungă de lumină pe interior. Se pune în locul unei plăci de tavan, la înălțimea 16."""
    p = piesa("Luminator", (x, 0, 0))
    G, H, r = 16, 6, 0.4
    for (a, b) in (((0, 0), (G, r)), ((0, G - r), (G, G)), ((0, 0), (r, G)), ((G - r, 0), (G, G))):
        cutie(p, "Bleumarin", (a[0], a[1], 0), (b[0], b[1], 1.0), tesire=0.05)            # rama de jos
        cutie(p, "Bleumarin", (a[0], a[1], H), (b[0], b[1], H + 0.5), tesire=0.05)        # rama de sus
    for (cx, cy) in ((0, 0), (G, 0), (0, G), (G, G)):
        cutie(p, "Bleumarin", (cx - 0.45, cy - 0.45, 0), (cx + 0.45, cy + 0.45, H + 0.5))  # stâlpi
    cutie(p, "Bleumarin", (0, G / 2 - 0.25, H + 0.3), (G, G / 2 + 0.25, H + 0.7))
    cutie(p, "Bleumarin", (G / 2 - 0.25, 0, H + 0.3), (G / 2 + 0.25, G, H + 0.7))
    for (a, b) in (((r, r - 0.05), (G - r, r)), ((r, G - r), (G - r, G - r + 0.05)), ((r - 0.05, r), (r, G - r)), ((G - r, r), (G - r + 0.05, G - r))):
        cutie(p, "Sticla", (a[0], a[1], 1.0), (b[0], b[1], H))
    cutie(p, "Sticla", (r, r, H + 0.1), (G - r, G - r, H + 0.2))
    for (a, b) in (((r, r), (G - r, r + 0.15)), ((r, G - r - 0.15), (G - r, G - r)), ((r, r), (r + 0.15, G - r)), ((G - r - 0.15, r), (G - r, G - r))):
        cutie(p, "Cyan", (a[0], a[1], 0.8), (b[0], b[1], 1.0))
    uneste(p)

def asteroid(x, nume, marime=6.0, samanta=0):
    """Rocă low-poly: icosferă deformată cu zgomot, turtită puțin."""
    rnd = random.Random(samanta)
    p = piesa(nume, (x, 0, 0))
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=marime / 2)
    for v in bm.verts:
        d = v.co.normalized()
        zg = math.sin(d.x * 3.1 + samanta) * math.cos(d.y * 2.7) + math.sin(d.z * 4.3 + samanta * 2)
        v.co *= 1 + 0.18 * zg + rnd.uniform(-0.07, 0.07)
    bmesh.ops.scale(bm, vec=(1, rnd.uniform(0.7, 0.95), rnd.uniform(0.55, 0.8)), verts=bm.verts)
    bmesh.ops.translate(bm, vec=(0, 0, marime * 0.4), verts=bm.verts)
    _obiect(p, "Roca", bm, "Roca")
    uneste(p)

# ---------------- construire: piesele în rând, ca la kit ----------------
X = 0
for f in (planta_palmier, planta_extraterestra, planta_copacel, banca, consola):
    f(X); X += 12
lada(X); X += 6
lada(X, 1.4, "LadaMica"); X += 6
drum(X); X += 10
luminator(X); X += 24
for i in range(3):
    asteroid(X, "Asteroid%d" % (i + 1), 6.0, samanta=i + 1); X += 10
