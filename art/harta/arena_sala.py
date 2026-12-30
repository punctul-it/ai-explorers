# Sala Arenei (place-ul separat „Arena”): scenă de concurs pentru 10 copii.
#
# Rulează fără interfață, din folderul proiectului:
#   blender --background --factory-startup --python art/harta/arena_sala.py
# Face: art/harta/Arena.blend, texturile din export/texturi/arena, un singur FBX cu texturile
# în el (export/camere/Arena/ArenaSala.fbx) și randarea din previzualizari/arena_sala.png.
#
# Referințe: scena ELEAGUE (podea neagră lucioasă, arce albe, birouri curbate cu ecranul în
# față) și emisiunea The Chase (coloane de lumină, trepte curbate, reflexii în podea).
#
# 1 unitate = 1 stud. Totul e așezat pe arce de cerc în jurul lui CENTRU, locul camerei:
#   unghi 0 = drept în spate, raza = distanța de la cameră. În Roblox: x = x, y = z, z = -y.
# Un obiect pe material (în Roblox un MeshPart are o singură culoare). Numele contează:
#   Sala_*    decorul fix           Pupitru_*  un pupitru (în Studio se clonează de 10 ori)
#   Final1..3 treptele podiumului   *_Neon / *_Accent  primesc materialul Neon în Studio
# Ecranele NU sunt aici: în Studio sunt plăci cu SurfaceGui, ca imaginea să lumineze.

import bpy, bmesh, os, math
import numpy as np
from mathutils import Vector, Matrix

BAZA = os.path.join(os.getcwd(), "art", "harta")
TEX = os.path.join(BAZA, "export", "texturi", "arena")
FBX = os.path.join(BAZA, "export", "camere", "Arena", "ArenaSala.fbx")
os.makedirs(TEX, exist_ok=True)
CENTRU = Vector((0, -22, 0))
rng = np.random.default_rng(11)

for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)

# ------------------------------------------------------------------ texturi
def salveaza(nume, rgb, culoare=True):
    h, w = rgb.shape[:2]
    if rgb.ndim == 2:
        rgb = np.repeat(rgb[..., None], 3, 2)
    px = np.concatenate([np.clip(rgb, 0, 1), np.ones((h, w, 1))], -1)[::-1].astype(np.float32)
    img = bpy.data.images.new(nume, w, h, alpha=False)
    if not culoare:
        img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = os.path.join(TEX, nume + ".png")
    img.file_format = "PNG"
    img.save()
    return img

def zgomot(n, k, oct=4, seed=0):
    r = np.random.default_rng(seed); out = np.zeros((n, n)); amp = 1; tot = 0
    for o in range(oct):
        kk = k * 2 ** o
        g = r.random((kk, kk)); g = np.pad(g, ((0, 1), (0, 1)), mode="wrap")
        x = np.linspace(0, kk, n, endpoint=False); i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f)
        a, b = g[i][:, i], g[i][:, i + 1]; c, d = g[i + 1][:, i], g[i + 1][:, i + 1]
        fx, fy = f[None], f[:, None]
        out += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy)
        tot += amp; amp *= .5
    return out / tot

def normala(h, p):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * p; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * p
    l = np.sqrt(dx * dx + dy * dy + 1)
    return np.stack([-dx / l * .5 + .5, dy / l * .5 + .5, 1 / l * .5 + .5], -1)

def panouri(nume, baza, seed, contrast, uzura, rug, metal, n=1024):
    """Placare cu panouri de mărimi diferite: rosturi, teșituri, șuruburi, grile de aer, uzură."""
    yy, xx = np.mgrid[0:n, 0:n] / n
    h = np.full((n, n), .5); ton = np.ones((n, n)); aer = np.zeros((n, n)); r = np.random.default_rng(seed)
    dr = []
    def taie(x0, y0, x1, y1, ad):
        w, hh = x1 - x0, y1 - y0
        if ad == 0 or (ad < 2 and r.random() < .25) or min(w, hh) < .2:
            dr.append((x0, y0, x1, y1)); return
        t = r.choice([.35, .5, .65])
        if w >= hh: m = x0 + w * t; taie(x0, y0, m, y1, ad - 1); taie(m, y0, x1, y1, ad - 1)
        else: m = y0 + hh * t; taie(x0, y0, x1, m, ad - 1); taie(x0, m, x1, y1, ad - 1)
    taie(0, 0, 1, 1, 4)
    muchie = np.zeros((n, n))
    for x0, y0, x1, y1 in dr:
        ix = (xx >= x0) & (xx < x1) & (yy >= y0) & (yy < y1)
        m = np.minimum(np.minimum(xx - x0, x1 - xx), np.minimum(yy - y0, y1 - yy))[ix]
        h[ix] += np.clip((m - .004) / .006, -1, 0) * .35
        ton[ix] *= 1 + (r.random() - .5) * contrast
        muchie[ix] = np.clip(1 - np.abs(m - .010) / .006, 0, 1)
        for bx in (x0 + .025, x1 - .025):
            for by in (y0 + .025, y1 - .025):
                d = np.hypot(xx - bx, yy - by); b = d < .007
                h[b] += .12; ton[b] *= .8
        if r.random() < .3 and (x1 - x0) > .25 and (y1 - y0) > .15:   # grilă de aer
            gx0, gx1 = x0 + .07, x1 - .07; gy0, gy1 = y0 + .05, y1 - .05
            g = (xx > gx0) & (xx < gx1) & (yy > gy0) & (yy < gy1)
            s = (np.sin(yy * 2 * np.pi * 48) > 0) & g
            h[s] -= .25; aer[s] = 1
    z = zgomot(n, 4, 5, seed); fir = zgomot(n, 64, 2, seed + 1)
    urme = np.clip((zgomot(n, 8, 5, seed + 2) - .56) * 6, 0, 1)
    b = np.array(baza)[None, None]
    col = b * (ton * (.9 + .2 * z) * (.97 + .06 * fir))[..., None] * (1 - .65 * aer[..., None])
    col += (muchie * urme * uzura)[..., None] * np.array([.55, .6, .7])
    rg = np.clip(rug + (z - .5) * .25 + aer * .3 - muchie * .08, .05, 1)
    mt = np.clip(metal + muchie * urme * .4, 0, 1)
    return (salveaza(nume + "_Culoare", col ** (1 / 2.2)), salveaza(nume + "_Relief", normala(h + fir * .01, 6), False),
            salveaza(nume + "_Rugozitate", rg, False), salveaza(nume + "_Metal", mt, False))

def podea(n=2048, raza=46):
    """Podeaua lucioasă, dintr-o singură imagine: hexagoane fine, inele și raze spre cameră."""
    v, u = np.mgrid[0:n, 0:n] / n
    x = (u - .5) * 2 * raza; y = (.5 - v) * 2 * raza          # y sus = în spate (ca în Blender)
    X, Y = x, y + PODEA_Y - CENTRU.y
    r = np.hypot(X, Y); a = np.degrees(np.arctan2(X, Y))
    s = 2.4; q = X / (s * math.sqrt(3)); w = Y / (s * 1.5)      # hexagoane
    # distanța până la marginea celui mai apropiat hexagon (două rețele dreptunghiulare)
    A = np.array([s * math.sqrt(3), s * 3])
    p1x = (X + A[0] / 2) % A[0] - A[0] / 2; p1y = (Y + A[1] / 2) % A[1] - A[1] / 2
    p2x = X % A[0] - A[0] / 2; p2y = Y % A[1] - A[1] / 2
    alege = p1x ** 2 + p1y ** 2 < p2x ** 2 + p2y ** 2
    hx, hy = np.where(alege, p1x, p2x), np.where(alege, p1y, p2y)
    cx, cy = np.round((X - hx) * 10), np.round((Y - hy) * 10)
    dm = s * math.sqrt(3) / 2 - np.maximum(np.abs(hx), np.abs(hx) * .5 + np.abs(hy) * math.sqrt(3) / 2)
    ids = (np.abs(np.sin(cx * 12.9898 + cy * 78.233) * 43758.5453)) % 1
    rost = np.clip(1 - dm / .07, 0, 1)
    z = zgomot(n, 6, 5, 3)
    col = np.array([.016, .024, .05])[None, None] * (.75 + .7 * ids + .3 * z)[..., None]
    col += (np.clip(1 - np.abs(dm - .16) / .05, 0, 1) * (ids > .72) * .8)[..., None] * np.array([.02, .16, .26])
    col *= (1 - .7 * rost)[..., None]
    for rr, g, c in ((11.2, .5, (.1, .5, .8)), (26.2, .35, (.1, .5, .8)), (37.6, .25, (.6, .3, .05))):
        col += (np.clip(1 - np.abs(r - rr) / g, 0, 1) ** 2 * .35)[..., None] * np.array(c)
    raze = np.clip(1 - np.abs(((a + 4.5) % 9) - 4.5) * np.radians(1) * r / .12, 0, 1) * ((r > 11.2) & (r < 37.6))
    col += (raze * .12)[..., None] * np.array([.2, .6, 1])
    rg = np.clip(.16 + rost * .4 + (ids - .5) * .08 + (z - .5) * .12, .05, 1)
    return (salveaza("Podea_Culoare", col ** (1 / 2.2)), salveaza("Podea_Relief", normala(-rost * .5, 2), False),
            salveaza("Podea_Rugozitate", rg, False), salveaza("Podea_Metal", np.full((n, n), .15), False))

def retea(nume, w, h, seed, centrala=False):
    """Imaginea ecranelor: o rețea neuronală luminoasă, în nuanțele stației."""
    r = np.random.default_rng(seed); yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = xx / w, yy / h
    sus, jos = np.array([.01, .05, .13]), np.array([.02, .20, .30])
    img = sus + (jos - sus) * (v ** 1.4)[..., None]
    img += (np.exp(-((v - .62) / .28) ** 2) * .22)[..., None] * np.array([.05, .75, .95])
    nr = 46; P = np.stack([r.random(nr) * w * 1.1 - w * .05, r.random(nr) * h], 1)
    if centrala:                                                # mijlocul liber, pentru titlu
        P = P[(np.abs(P[:, 0] / w - .5) > .30) | (np.abs(P[:, 1] / h - .5) > .36)]
    lum = np.zeros((h, w, 3))
    for i in range(len(P)):
        for j in np.argsort(np.hypot(*(P - P[i]).T))[1:4]:
            d = P[j] - P[i]; L = np.hypot(*d)
            if L > w * .28: continue
            t = np.clip(((xx - P[i, 0]) * d[0] + (yy - P[i, 1]) * d[1]) / L ** 2, 0, 1)
            e = np.hypot(xx - P[i, 0] - t * d[0], yy - P[i, 1] - t * d[1])
            lum += (np.clip(1.2 - e / 1.3, 0, 1) * .35 + np.exp(-e / 7) * .10)[..., None] * np.array([.2, .8, 1])
    for k, p in enumerate(P):
        e = np.hypot(xx - p[0], yy - p[1]); R = r.uniform(3, 8)
        c = np.array([1, .66, .2]) if k % 7 == 0 else np.array([.35, .9, 1])
        lum += (np.clip(R - e, 0, 1) + np.exp(-e / (R * 2.2)) * .55)[..., None] * c
    img = img + lum
    img *= (.88 + .12 * np.sin(yy * np.pi / 2))[..., None]
    return salveaza(nume, np.clip(img, 0, 1) ** (1 / 1.9))

PODEA_Y = -6                 # centrul podelei pe Y
T_METAL = panouri("Metal", (.035, .05, .095), 5, .5, .35, .42, .45)
T_ALB = panouri("Alb", (.62, .68, .76), 9, .14, .0, .35, .05)
T_PODEA = podea()
for i, sd in enumerate((21, 22, 23, 24)):
    retea(f"Ecran_Lateral{i + 1}", 1024, 820, sd)
retea("Ecran_Centru", 1024, 560, 30, True)

# ------------------------------------------------------------------ materiale
def material(nume, tex=None, culoare=None, emisie=0):
    m = bpy.data.materials.new(nume)
    m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    if tex:
        for im, soc in zip(tex, ("Base Color", "Normal", "Roughness", "Metallic")):
            t = nt.nodes.new("ShaderNodeTexImage"); t.image = im
            if soc == "Normal":
                nm = nt.nodes.new("ShaderNodeNormalMap")
                nt.links.new(t.outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
            else:
                nt.links.new(t.outputs[0], b.inputs[soc])
    else:
        b.inputs["Base Color"].default_value = (*culoare, 1); b.inputs["Roughness"].default_value = .35
        if emisie:
            b.inputs["Emission Color"].default_value = (*culoare, 1); b.inputs["Emission Strength"].default_value = emisie
    return m

M = {"Metal": material("Ar_Metal", T_METAL), "Alb": material("Ar_Alb", T_ALB), "Podea": material("Ar_Podea", T_PODEA),
     "Neon": material("Ar_Neon", None, (.08, .72, 1), 5), "Accent": material("Ar_Accent", None, (1, .42, .06), 5),
     "Negru": material("Ar_Negru", None, (.008, .011, .02)),
     "Rosu": material("Ar_Rosu", None, (.8, .07, .07), 1.2), "Albastru": material("Ar_Albastru", None, (.04, .2, .9), 1.2),
     "Galben": material("Ar_Galben", None, (.85, .45, .03), 1.2), "Verde": material("Ar_Verde", None, (.03, .5, .16), 1.2),
     "Aur": material("Ar_Aur", None, (.9, .55, .08)), "Argint": material("Ar_Argint", None, (.55, .62, .72)),
     "Bronz": material("Ar_Bronz", None, (.6, .26, .09))}
for k in ("Aur", "Argint", "Bronz"):
    b = next(n for n in M[k].node_tree.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Metallic"].default_value = .7

# ------------------------------------------------------------------ geometrie
PIESE = {}                                            # (grup, material) -> bmesh
def bm_de(grup, mat):
    return PIESE.setdefault((grup, mat), bmesh.new())

def polar(a, r, z=0):
    a = math.radians(a)
    return Vector((CENTRU.x + r * math.sin(a), CENTRU.y + r * math.cos(a), z))

def asezat(a, r, z=0):
    """Matrice: punctul de pe arc, cu -Y local spre cameră."""
    return Matrix.Translation(polar(a, r, z)) @ Matrix.Rotation(-math.radians(a), 4, "Z")

def adauga(grup, mat, bm):
    d = bm_de(grup, mat); me = bpy.data.meshes.new("t"); bm.to_mesh(me); bm.free(); d.from_mesh(me); bpy.data.meshes.remove(me)

def cutie(grup, mat, dim, mtx=Matrix(), tes=0.0, seg=1):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=dim, verts=bm.verts)
    if tes: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=tes, segments=seg, affect="EDGES", profile=.6)
    bm.transform(mtx); adauga(grup, mat, bm)

def prisma(grup, mat, puncte, adanc, mtx=Matrix(), tes=0.0):
    """Contur în planul XZ, scos pe Y cu „adanc”, centrat."""
    bm = bmesh.new(); vs = [bm.verts.new((x, -adanc / 2, z)) for x, z in puncte]
    f = bm.faces.new(vs); ex = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, vec=(0, adanc, 0), verts=[e for e in ex["geom"] if isinstance(e, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if tes: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=tes, segments=1, affect="EDGES")
    bm.transform(mtx); adauga(grup, mat, bm)

def arc(grup, mat, profil, a0, a1, seg, inchis=True):
    """Rotește un contur (rază, înălțime) în jurul camerei, de la unghiul a0 la a1."""
    bm = bmesh.new(); ran = []
    for i in range(seg + 1):
        a = a0 + (a1 - a0) * i / seg
        ran.append([bm.verts.new(polar(a, r, z)) for r, z in profil])
    n = len(profil)
    for i in range(seg):
        for j in range(n if inchis else n - 1):
            k = (j + 1) % n
            bm.faces.new((ran[i][j], ran[i][k], ran[i + 1][k], ran[i + 1][j]))
    if inchis:
        bm.faces.new(ran[0]); bm.faces.new(ran[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); adauga(grup, mat, bm)

def drept(r0, r1, z0, z1):
    return [(r0, z0), (r0, z1), (r1, z1), (r1, z0)]

def inel(grup, mat, c, R, sec, seg=48, a0=0, a1=360):
    """Tor cu secțiune dreptunghiulară sec=(lățime, înălțime), orizontal."""
    bm = bmesh.new(); w, h = sec[0] / 2, sec[1] / 2; ran = []
    tot = a1 - a0 >= 360; nr = seg if tot else seg + 1
    for i in range(nr):
        a = math.radians(a0 + (a1 - a0) * i / seg)
        ran.append([bm.verts.new((c[0] + (R + dx) * math.sin(a), c[1] + (R + dx) * math.cos(a), c[2] + dz)) for dx, dz in ((-w, -h), (-w, h), (w, h), (w, -h))])
    for i in range(seg):
        A, B = ran[i], ran[(i + 1) % nr]
        for j in range(4): bm.faces.new((A[j], A[(j + 1) % 4], B[(j + 1) % 4], B[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); adauga(grup, mat, bm)

def bara(grup, mat, p0, p1, gros, lat=6):
    d = Vector(p1) - Vector(p0); bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=lat, radius1=gros, radius2=gros, depth=d.length)
    bm.transform(Matrix.Translation((Vector(p0) + Vector(p1)) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()); adauga(grup, mat, bm)

def con(grup, mat, r0, r1, h, mtx, lat=12, capace=True):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=capace, segments=lat, radius1=r0, radius2=r1, depth=h)
    bm.transform(mtx); adauga(grup, mat, bm)

S = "Sala"
# Podeaua: un disc, cu imaginea ei
bm = bmesh.new(); bmesh.ops.create_circle(bm, cap_ends=True, segments=64, radius=46); bm.transform(Matrix.Translation((0, PODEA_Y, 0)))
adauga(S, "Podea", bm)

# Platforma podiumului, în față, la mijloc
PF = (0, -9.5)
for R, z0, z1, mat in ((9.6, 0, .28, "Metal"), (8.9, .28, .5, "Metal")):
    con(S, mat, R, R - .12, z1 - z0, Matrix.Translation((PF[0], PF[1], (z0 + z1) / 2)), 48)
inel(S, "Neon", (PF[0], PF[1], .3), 9.2, (.16, .1), 64)
inel(S, "Accent", (PF[0], PF[1], .51), 8.2, (.12, .05), 64)

# Treapta din față (4 pupitre): 1 stud înălțime, muchie albă, dungă de lumină dedesubt
arc(S, "Metal", [(17.6, 0), (17.3, .75), (26.4, .75), (26.4, 0)], -42, 42, 28)
arc(S, "Alb", [(17.0, .72), (17.0, 1.0), (17.8, 1.0), (17.8, .72)], -42.6, 42.6, 28)
arc(S, "Metal", drept(17.8, 26.4, .7, .98), -42, 42, 28)
arc(S, "Neon", drept(17.32, 17.5, .50, .66), -42, 42, 28)
# Treapta din spate (6 pupitre): 4,5 studs, cu fața din panouri și lumini între ele
arc(S, "Metal", [(26.9, 0), (26.4, 4.1), (36.6, 4.1), (36.6, 0)], -48, 48, 32)
arc(S, "Metal", drept(26.8, 36.6, 4.0, 4.48), -48, 48, 32)
arc(S, "Alb", [(25.9, 4.1), (25.9, 4.5), (26.9, 4.5), (26.9, 4.1)], -48.6, 48.6, 32)
arc(S, "Neon", drept(26.25, 26.5, 3.86, 4.06), -48, 48, 32)
for i in range(16):
    a = -45 + i * 6
    m = asezat(a, 26.55, 2.45) @ Matrix.Rotation(math.radians(7), 4, "X")
    cutie(S, "Alb", (2.35, .3, 2.1), m, .12)
    cutie(S, "Negru", (1.9, .1, 1.6), m @ Matrix.Translation((0, -.14, 0)), .04)
    for k in range(3):
        cutie(S, "Accent" if k == 1 else "Neon", (1.2, .06, .09), m @ Matrix.Translation((0, -.2, -.45 + k * .45)))
# Scări la capete
for sg in (-1, 1):
    for k in range(4):
        arc(S, "Metal", drept(26.4 - 1.1 * (4 - k), 27.4, 0, 1.0 + .86 * (k + 1) - .05), sg * 43.2, sg * 47.4, 2)
        arc(S, "Neon", drept(26.4 - 1.1 * (4 - k) - .05, 26.4 - 1.1 * (4 - k) + .06, 1.0 + .86 * (k + 1) - .2, 1.0 + .86 * (k + 1) - .1), sg * 43.4, sg * 47.2, 2)

# Peretele din spate: soclu, cornișă, ramele ecranelor. Ecranele laterale: 4 pe fiecare parte,
# late de 13°, între 21° și 73°; cel din mijloc, drept, de 28 x 15,5.
RP = 40.0; LAT = 2 * RP * math.tan(math.radians(6.5))
arc(S, "Metal", [(39.4, 0), (39.0, 4.6), (41.6, 4.6), (41.6, 0)], -76, 76, 40)
arc(S, "Alb", [(38.6, 4.6), (38.6, 5.3), (41.6, 5.3), (41.6, 4.6)], -76.5, 76.5, 40)
arc(S, "Accent", drept(38.5, 38.7, 4.86, 5.04), -76, 76, 40)
arc(S, "Metal", [(39.2, 20.6), (38.4, 21.2), (38.4, 22.6), (41.6, 22.6), (41.6, 20.6)], -76, 76, 40)
arc(S, "Neon", drept(38.35, 38.5, 21.35, 21.5), -76, 76, 40)
for sg in (-1, 1):
    for i in range(4):
        m = asezat(sg * (27.5 + 13 * i), RP, 13)
        cutie(S, "Negru", (LAT + .1, .5, 15.4), m @ Matrix.Translation((0, .5, 0)))
        for z in (-7.45, 7.45): cutie(S, "Metal", (LAT, .7, .5), m @ Matrix.Translation((0, 0, z)), .08)
    for i in range(5):                                            # coloanele de lumină dintre ecrane
        m = asezat(sg * (21 + 13 * i), RP - .3, 13)
        cutie(S, "Metal", (1.3, 1.5, 16.4), m, .2)
        cutie(S, "Neon", (.34, .16, 14.6), m @ Matrix.Translation((0, -.78, 0)))
m = Matrix.Translation((0, CENTRU.y + 37.6, 13.2))                # ecranul din mijloc
cutie(S, "Negru", (28.6, .5, 16), m @ Matrix.Translation((0, .5, 0)))
for z in (-8.1, 8.1): cutie(S, "Alb", (30.4, 1.4, .9), m @ Matrix.Translation((0, 0, z)), .22)
for sg in (-1, 1):
    cutie(S, "Alb", (.9, 1.4, 17), m @ Matrix.Translation((sg * 14.8, 0, 0)), .22)
    cutie(S, "Accent", (.16, .12, 14.8), m @ Matrix.Translation((sg * 14.8, -.72, 0)))
for z in (-8.1, 8.1): cutie(S, "Accent", (27.6, .12, .16), m @ Matrix.Translation((0, -.72, z)))

# Arcele albe: urcă pe lângă perete și se curbează peste scenă, cu lumină pe interior
def arcada(a):
    cale = [(38.2, 0), (38.2, 9), (38.2, 17)] + [(38.2 - 15 * (1 - math.cos(t)), 17 + 9.5 * math.sin(t)) for t in np.linspace(.16, math.pi / 2, 9)]
    for mat, lat, g0, g1 in (("Alb", 1.5, 0, 1.3), ("Metal", .9, -.12, .1), ("Neon", .26, -.2, -.06)):
        bm = bmesh.new(); ran = []; A = asezat(a, 0)
        for i, (r, z) in enumerate(cale):
            p, q = cale[max(i - 1, 0)], cale[min(i + 1, len(cale) - 1)]
            t = Vector((q[0] - p[0], q[1] - p[1])).normalized(); nr = Vector((t.y, -t.x))      # spre exterior
            ran.append([bm.verts.new(A @ Vector((sx * lat / 2, r + nr.x * g, z + nr.y * g))) for sx, g in ((-1, g0), (1, g0), (1, g1), (-1, g1))])
        for i in range(len(ran) - 1):
            for j in range(4): bm.faces.new((ran[i][j], ran[i][(j + 1) % 4], ran[i + 1][(j + 1) % 4], ran[i + 1][j]))
        bm.faces.new(ran[0]); bm.faces.new(ran[-1][::-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        adauga(S, mat, bm)
    cutie(S, "Alb", (2.6, 2.4, 1.2), asezat(a, 38.6, .6), .25)
for a in (-60, -34, 34, 60): arcada(a)

# Grinda rotundă cu reflectoare, deasupra scenei
GC = (0, 3.0)
for R, z in ((14, 20.4), (14, 22.0), (12.6, 21.2)): inel(S, "Metal", (GC[0], GC[1], z), R, (.34, .34), 40)
inel(S, "Neon", (GC[0], GC[1], 20.16), 14, (.18, .12), 40)
for i in range(40):
    t0, t1 = (2 * math.pi * k / 40 for k in (i, i + 1)); f = lambda t, R, z: (GC[0] + R * math.sin(t), GC[1] + R * math.cos(t), z)
    bara(S, "Metal", f(t0, 14, 20.4), f(t1, 14, 22.0), .08, 4); bara(S, "Metal", f(t0, 14, 20.4 if i % 2 else 22), f(t0, 12.6, 21.2), .08, 4)
for i in range(10):
    t = 2 * math.pi * (i + .5) / 10; p = Vector((GC[0] + 14 * math.sin(t), GC[1] + 14 * math.cos(t), 18.9))
    tinta = Vector((GC[0] + 5 * math.sin(t), GC[1] - 4 + 5 * math.cos(t), 0)); rot = (p - tinta).to_track_quat("Z", "Y").to_matrix().to_4x4()
    bara(S, "Metal", p + Vector((0, 0, .4)), p + Vector((0, 0, 1.5)), .12, 6)
    con(S, "Metal", .85, .5, 1.5, Matrix.Translation(p) @ rot, 12)
    con(S, "Neon", .68, .68, .1, Matrix.Translation(p) @ rot @ Matrix.Translation((0, 0, -.76)), 12)
for a in (-34, 34, -60, 60):
    e = polar(a, 23.2, 26.4); bara(S, "Metal", e, Vector((GC[0], GC[1], 0)) + (Vector((e.x, e.y, 0)) - Vector((GC[0], GC[1], 0))).normalized() * 14 + Vector((0, 0, 22)), .12, 6)

# ---- Pupitrul (la origine, mijlocul bazei; ecranul spre -Y, adică spre cameră)
P = "Pupitru"
L, A0, A1 = 2.5, 1.5, 2.9
fata = [(-2.1, .35), (2.1, .35), (2.45, 2.75), (-2.45, 2.75)]
prisma(P, "Metal", fata, 1.5, Matrix.Translation((0, .15, 0)), .12)
cutie(P, "Metal", (4.4, 2.3, .35), Matrix.Translation((0, .1, .18)), .1)
for sg in (-1, 1):                                                   # aripile albe, curbate
    bm = bmesh.new(); ran = []
    for i in range(9):
        t = i / 8; z = .2 + 2.75 * t; x = 1.95 + .95 * (t ** 2) ; y = -.95 + .25 * math.sin(t * math.pi)
        ran.append([bm.verts.new((sg * xx, yy, z)) for xx, yy in ((x - .32, y), (x + .22, y + .12), (x + .3, 1.0), (x - .2, 1.0))])
    for i in range(8):
        for j in range(4): bm.faces.new((ran[i][j], ran[i][(j + 1) % 4], ran[i + 1][(j + 1) % 4], ran[i + 1][j]))
    bm.faces.new(ran[0]); bm.faces.new(ran[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); adauga(P, "Alb", bm)
    bm = bmesh.new(); ran = []
    for i in range(9):
        t = i / 8; z = .3 + 2.55 * t; x = 1.95 + .95 * (t ** 2) - .36; y = -1.0 + .25 * math.sin(t * math.pi)
        ran.append([bm.verts.new((sg * xx, yy, z)) for xx, yy in ((x - .07, y), (x + .07, y), (x + .07, y + .2), (x - .07, y + .2))])
    for i in range(8):
        for j in range(4): bm.faces.new((ran[i][j], ran[i][(j + 1) % 4], ran[i + 1][(j + 1) % 4], ran[i + 1][j]))
    bm.faces.new(ran[0]); bm.faces.new(ran[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); adauga(P, "Accent", bm)
cutie(P, "Negru", (3.3, .2, 1.75), Matrix.Translation((0, -.66, 1.6)), .06)             # locul ecranului
blat = Matrix.Translation((0, .1, 3.02)) @ Matrix.Rotation(math.radians(-9), 4, "X")
cutie(P, "Alb", (5.9, 2.4, .3), blat, .12)
cutie(P, "Negru", (4.6, 1.5, .08), blat @ Matrix.Translation((0, 0, .16)), .03)
cutie(P, "Accent", (5.5, .06, .09), blat @ Matrix.Translation((0, -1.2, 0)))
for i, c in enumerate(("Rosu", "Albastru", "Galben", "Verde")):
    con(P, c, .36, .3, .2, blat @ Matrix.Translation((-1.5 + i, 0, .28)), 14)

# ---- Treptele podiumului final
for i, (x, h, mat) in enumerate(((0, 3.6, "Aur"), (-5.5, 2.5, "Argint"), (5.5, 1.7, "Bronz"))):
    g = f"Final{i + 1}"; oct8 = lambda r: [(r * math.cos(math.radians(22.5 + 45 * k)), r * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]
    for m2, r0, r1, z0, z1 in (("Metal", 2.72, 2.6, 0, h - .5), (mat, 2.75, 2.75, h - .5, h - .22), ("Alb", 2.62, 2.55, h - .22, h), ("Neon", 2.85, 2.85, .12, .24)):
        bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=r0, radius2=r1, depth=z1 - z0)
        bm.transform(Matrix.Translation((x, PF[1], .5 + (z0 + z1) / 2)) @ Matrix.Rotation(math.radians(22.5), 4, "Z")); adauga(g, m2, bm)

# ------------------------------------------------------------------ obiecte, UV, umbrire
TILE = {"Metal": 9.0, "Alb": 11.0}
tri = 0
for (grup, mat), bm in PIESE.items():
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005); bm.normal_update()
    uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        for l in f.loops:
            c = l.vert.co
            if mat == "Podea":
                l[uv].uv = (c.x / 92 + .5, (c.y - PODEA_Y) / 92 + .5)
            else:                                              # proiecție pe cutie, la scara lumii
                k = TILE.get(mat, 8) * (.45 if grup != "Sala" else 1)
                if abs(n.z) > .6: p = (c.x, c.y)
                else:
                    t = Vector((-n.y, n.x, 0)).normalized(); p = (c.dot(t), c.z)
                l[uv].uv = (p[0] / k, p[1] / k)
    me = bpy.data.meshes.new(f"{grup}_{mat}"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(f"{grup}_{mat}", me); bpy.context.scene.collection.objects.link(o); me.materials.append(M[mat])
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(32))
    me.calc_loop_triangles(); tri += len(me.loop_triangles); print("PIESA", o.name, len(me.loop_triangles))
print("TRIUNGHIURI", tri)

# ------------------------------------------------------------------ export
obiecte = list(bpy.context.scene.objects)
# pupitrul stă la origine: îl ducem deoparte, ca la import să nu fie în mijlocul scenei
for o in obiecte:
    if o.name.startswith("Pupitru"): o.location = (60, 0, 0)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.fbx(filepath=FBX, use_selection=True, object_types={"MESH"}, path_mode="COPY", embed_textures=True,
                         mesh_smooth_type="FACE", bake_anim=False, add_leaf_bones=False)
for o in obiecte:
    if o.name.startswith("Pupitru"): o.location = (0, 0, 0)

# ------------------------------------------------------------------ previzualizare (doar pentru noi)
UNGHI = [(-9, 22.5, 1), (9, 22.5, 1), (-6.5, 32, 4.5), (6.5, 32, 4.5), (-27, 22.5, 1), (27, 22.5, 1), (-19.5, 32, 4.5), (19.5, 32, 4.5), (-32.5, 32, 4.5), (32.5, 32, 4.5)]
cul = bpy.data.collections.new("Previzualizare"); bpy.context.scene.collection.children.link(cul)
pup = [o for o in obiecte if o.name.startswith("Pupitru")]
for a, r, z in UNGHI:
    for o in pup:
        c = o.copy(); c.matrix_world = asezat(a, r - 3, z); cul.objects.link(c)
    bpy.ops.mesh.primitive_cylinder_add(radius=.9, depth=4.6)
    c = bpy.context.object; c.matrix_world = asezat(a, r, z + 2.3); c.data.materials.append(M["Argint"])
for o in pup: o.hide_render = True; o.hide_viewport = True
def ecran(nume, img, lat, inalt, mtx, oglinda=False):
    me = bpy.data.meshes.new(nume); x, z = lat / 2, inalt / 2
    me.from_pydata([(-x, 0, -z), (x, 0, -z), (x, 0, z), (-x, 0, z)], [], [(0, 1, 2, 3)]); uv = me.uv_layers.new()
    for l, t in zip(uv.data, ((0, 0), (1, 0), (1, 1), (0, 1))): l.uv = t
    m = bpy.data.materials.new(nume); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images[img]; e = nt.nodes.new("ShaderNodeEmission"); e.inputs[1].default_value = 1.1
    out = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(t.outputs[0], e.inputs[0]); nt.links.new(e.outputs[0], out.inputs[0])
    me.materials.append(m); o = bpy.data.objects.new(nume, me); o.matrix_world = mtx; cul.objects.link(o)
for sg in (-1, 1):
    for i in range(4):
        ecran(f"E{sg}{i}", f"Ecran_Lateral{(i if sg > 0 else 3 - i) + 1}", LAT - 1.1, 14.4, asezat(sg * (27.5 + 13 * i), RP, 13) @ Matrix.Translation((0, .2, 0)))
ecran("EC", "Ecran_Centru", 28.4, 15.5, Matrix.Translation((0, CENTRU.y + 37.7, 13.2)))
def lumina(tip, loc, en, cul_, **k):
    d = bpy.data.lights.new("L", tip); d.energy = en; d.color = cul_
    for a, b in k.items(): setattr(d, a, b)
    o = bpy.data.objects.new("L", d); o.location = loc; cul.objects.link(o); return o
for i in range(10):
    t = 2 * math.pi * (i + .5) / 10; p = Vector((14 * math.sin(t), 3 + 14 * math.cos(t), 18)); o = lumina("SPOT", p, 9000, (.75, .88, 1), spot_size=.9, spot_blend=.6)
    o.rotation_euler = (p - Vector((5 * math.sin(t), -1 + 5 * math.cos(t), 0))).to_track_quat("Z", "Y").to_euler()
lumina("AREA", (0, -24, 22), 3500, (.7, .8, 1), size=20).rotation_euler = (math.radians(35), 0, 0)
sc = bpy.context.scene
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.02, .03, .07, 1); bg.inputs[1].default_value = .6
cam = bpy.data.cameras.new("C"); co = bpy.data.objects.new("C", cam); cul.objects.link(co); sc.camera = co
co.location = (0, -26, 8.6); co.rotation_euler = (math.radians(89), 0, 0); cam.sensor_fit = "VERTICAL"; cam.angle = math.radians(62)
sc.render.resolution_x, sc.render.resolution_y = 1400, 700
try: sc.render.engine = "CYCLES"; sc.cycles.samples = 48; sc.cycles.use_denoising = True
except Exception as e: print("motor", e)
try:
    pr = bpy.context.preferences.addons["cycles"].preferences; pr.compute_device_type = "OPTIX"; pr.refresh_devices()
    for d in pr.devices: d.use = d.type == "OPTIX"
    sc.cycles.device = "GPU"
except Exception as e: print("gpu", e)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BAZA, "Arena.blend"))
sc.render.filepath = os.path.join(BAZA, "previzualizari", "arena_sala.png"); bpy.ops.render.render(write_still=True)
print("GATA")
