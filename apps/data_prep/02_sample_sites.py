"""Sample floodplains of the Dennis et al. beaver floodplain model and export their outlines.

Usage: python 02_sample_sites.py <floodplainBeaverData dir> <floodplains.csv from step 01> <out dir>
Writes <out dir>/sites.csv (one row per sampled floodplain, with its predictors)
and <out dir>/outlines.csv (simplified outlines of the same floodplains, WGS84).
"""
import sys, csv, math, random
import shapefile
from pyproj import Transformer

D, GEOM, OUT = sys.argv[1:4]
N_SITES, MIN_AREA = 250, 10_000  # floodplains of at least 1 ha at 1.5 m dam height
random.seed(2026)

rows = [r for r in csv.DictReader(open(GEOM)) if float(r["area15"]) >= MIN_AREA]
rows = sorted(random.sample(rows, N_SITES), key=lambda r: int(r["id"]))
keep = {int(r["id"]) for r in rows}

def simplify(pts, tol):  # Douglas-Peucker
    if len(pts) < 3:
        return pts
    (x0, y0), (x1, y1) = pts[0], pts[-1]
    L = math.hypot(x1 - x0, y1 - y0) or 1e-9
    d = [abs((y1 - y0) * x - (x1 - x0) * y + x1 * y0 - y1 * x0) / L for x, y in pts]
    i = max(range(len(d)), key=d.__getitem__)
    if d[i] <= tol:
        return [pts[0], pts[-1]]
    return simplify(pts[:i + 1], tol)[:-1] + simplify(pts[i:], tol)

tr = Transformer.from_crs("EPSG:2056", "EPSG:4326", always_xy=True)
with open(f"{OUT}/outlines.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["id", "part", "lon", "lat"])
    for i, s in enumerate(shapefile.Reader(f"{D}/floodplains1_5_Cantons").iterShapes()):
        if i not in keep:
            continue
        parts = list(s.parts) + [len(s.points)]
        for p in range(len(s.parts)):
            ring = s.points[parts[p]:parts[p + 1]]
            # outer rings only (clockwise in shapefiles), skip slivers
            a = sum(x0 * y1 - x1 * y0 for (x0, y0), (x1, y1) in zip(ring, ring[1:])) / 2
            if a > -200:
                continue
            # a closed ring starts and ends at the same point: split it at the vertex
            # farthest from the start and simplify the two halves separately
            far = max(range(len(ring)), key=lambda k: math.dist(ring[0], ring[k]))
            simple = simplify(ring[:far + 1], 4.0)[:-1] + simplify(ring[far:], 4.0)
            for x, y in simple:
                lon, lat = tr.transform(x, y)
                w.writerow([i, p, round(lon, 6), round(lat, 6)])

with open(f"{OUT}/sites.csv", "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["fp_id", "lon", "lat", "east_km", "north_km", "area15_ha", "area05_ha", "share05", "shape_index"])
    for r in rows:
        a15, a05, per = float(r["area15"]), float(r["area05"]), float(r["perim15"])
        w.writerow([r["id"], round(float(r["lon"]), 6), round(float(r["lat"]), 6),
                    round(float(r["x"]) / 1000, 3), round(float(r["y"]) / 1000, 3),
                    round(a15 / 1e4, 3), round(a05 / 1e4, 3), round(min(a05 / a15, 1), 4),
                    round(per / (2 * math.sqrt(math.pi * a15)), 3)])
print("sites:", len(rows))
