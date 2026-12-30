# Texturile stației (rulat în Blender; desenate din cod cu numpy, ca să se poată regla).
# Fiecare textură are o hartă de culoare (aproape albă/gri, ca în Roblox să se poată
# colora cu Color-ul piesei) și o hartă de relief (normal map). Se salvează în
# art/harta/export/texturi/ și se folosesc în Roblox:
#   Podea, Perete  -> MaterialVariant (se repetă singure pe toate piesele, StudsPerTile)
#   Avertizare, Ventilatie -> Decal / Texture pe piese plate
import bpy, os
import numpy as np

# Rulează din rădăcina proiectului sau schimbă calea.
DIR = os.path.abspath(os.path.join("art", "harta", "export", "texturi"))
os.makedirs(DIR, exist_ok=True)
N = 1024
rng = np.random.default_rng(7)

def zgomot(n, scara, oct=4, seed=0):
    """Zgomot neted (value noise pe octave), valori ~0..1."""
    r = np.random.default_rng(seed)
    out = np.zeros((n, n))
    amp, total = 1.0, 0.0
    for o in range(oct):
        k = int(scara * 2 ** o)
        grila = r.random((k + 1, k + 1))
        grila[-1, :] = grila[0, :]; grila[:, -1] = grila[:, 0]   # se repetă fără cusătură
        x = np.linspace(0, k, n, endpoint=False)
        i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f)
        a = grila[i][:, i]; b = grila[i][:, i + 1]; c = grila[i + 1][:, i]; d = grila[i + 1][:, i + 1]
        fx = f[None, :]; fy = f[:, None]
        out += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy)
        total += amp; amp *= 0.5
    return out / total

def normal_din_inaltime(h, putere=3.0):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * putere
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * putere
    nz = np.ones_like(h)
    l = np.sqrt(dx * dx + dy * dy + nz * nz)
    return np.stack([(-dx / l) * 0.5 + 0.5, (dy / l) * 0.5 + 0.5, (nz / l) * 0.5 + 0.5], -1)

def salveaza(nume, rgb, alfa=None):
    n = rgb.shape[0]
    a = np.ones((n, n)) if alfa is None else alfa
    px = np.concatenate([np.clip(rgb, 0, 1), a[..., None]], -1)[::-1].astype(np.float32)  # Blender: rândul 0 e jos
    img = bpy.data.images.get(nume) or bpy.data.images.new(nume, n, n, alpha=True)
    if img.size[0] != n: img.scale(n, n)
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = os.path.join(DIR, nume + ".png"); img.file_format = "PNG"; img.save()
    return img

yy, xx = np.mgrid[0:N, 0:N] / N

def podea():
    """Un panou de podea (8×8 studs): îmbinări adâncite pe margini, șuruburi în colțuri,
    o zonă antiderapantă cu romburi în mijloc și puțină uzură."""
    h = np.full((N, N), 0.6)
    marg = np.minimum(np.minimum(xx, 1 - xx), np.minimum(yy, 1 - yy))
    h -= 0.5 * np.clip(1 - marg / 0.012, 0, 1)                       # îmbinarea
    h += 0.08 * np.clip((marg - 0.012) / 0.02, 0, 1)                 # teșitura
    for cx in (0.06, 0.94):
        for cy in (0.06, 0.94):
            d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
            h += 0.12 * np.clip(1 - d / 0.018, 0, 1) ** 0.5           # șurubul
            h -= 0.08 * ((np.abs(xx - cx) < 0.0025) & (d < 0.014))     # crestătura
    # antiderapant: romburi mici, într-un pătrat central
    zona = (np.abs(xx - 0.5) < 0.3) & (np.abs(yy - 0.5) < 0.3)
    u, v = (xx * 40) % 1, (yy * 40) % 1
    romb = (np.abs(u - 0.5) + np.abs(v - 0.5)) < 0.22
    h += 0.05 * (zona & romb)
    uzura = zgomot(N, 4, 5, seed=1)
    culoare = 0.86 + 0.06 * (uzura - 0.5) - 0.25 * np.clip(1 - marg / 0.012, 0, 1) - 0.04 * (zona & romb)
    zgarieturi = (zgomot(N, 60, 2, seed=3) > 0.78) * 0.03
    culoare -= zgarieturi
    rgb = np.stack([culoare * 0.97, culoare * 0.99, culoare], -1)
    salveaza("Podea_Culoare", rgb)
    salveaza("Podea_Relief", normal_din_inaltime(h, 4.0))

def perete():
    """Panou de perete (8×8 studs): metal periat orizontal, o îmbinare și nituri."""
    periat = zgomot(N, 2, 3, seed=5) * 0.4 + np.random.default_rng(9).random((N, 1)) * 0.6
    h = np.full((N, N), 0.6)
    imb = np.abs(yy - 0.5) < 0.006
    h -= 0.4 * imb
    for cx in np.linspace(0.08, 0.92, 7):
        for cy in (0.46, 0.54):
            d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
            h += 0.1 * np.clip(1 - d / 0.01, 0, 1) ** 0.5
    culoare = 0.84 + 0.05 * (periat - 0.5) - 0.2 * imb
    rgb = np.stack([culoare * 0.97, culoare * 0.99, culoare], -1)
    salveaza("Perete_Culoare", rgb)
    salveaza("Perete_Relief", normal_din_inaltime(h, 2.5))

def avertizare():
    """Dungi galben-negru la 45°, cu margini puțin uzate."""
    n = 512
    y, x = np.mgrid[0:n, 0:n] / n
    dunga = ((x + y) * 6) % 1 < 0.5
    uz = zgomot(n, 8, 3, seed=11)
    galben = np.array([0.98, 0.78, 0.08]); negru = np.array([0.06, 0.06, 0.07])
    rgb = np.where(dunga[..., None], galben, negru) * (0.92 + 0.12 * uz[..., None])
    salveaza("Avertizare", rgb)

def ventilatie():
    """Grilă de ventilație: fante orizontale închise, pe fond transparent la margini."""
    n = 512
    y, x = np.mgrid[0:n, 0:n] / n
    rama = (np.abs(x - 0.5) < 0.47) & (np.abs(y - 0.5) < 0.47)
    fanta = rama & (((y * 9) % 1) < 0.55) & (np.abs(x - 0.5) < 0.4) & (np.abs(y - 0.5) < 0.4)
    c = np.where(fanta, 0.08, 0.32)
    rgb = np.stack([c, c * 1.05, c * 1.15], -1)
    salveaza("Ventilatie", rgb, np.where(rama, 1.0, 0.0))

podea(); perete(); avertizare(); ventilatie()
