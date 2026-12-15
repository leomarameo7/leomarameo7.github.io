"""Per-polygon geometry of the Dennis et al. beaver floodplain model (1.5 m and 0.5 m dams).
Writes one row per 1.5 m floodplain polygon: area, perimeter, centroid (LV95 and WGS84),
and the area of 0.5 m floodplain polygons whose centroid falls inside it."""
import sys, csv, math, collections
import shapefile
from pyproj import Transformer

D = sys.argv[1]; OUT = sys.argv[2]

def ring_stats(pts):
    a = cx = cy = 0.0; per = 0.0
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        c = x0 * y1 - x1 * y0
        a += c; cx += (x0 + x1) * c; cy += (y0 + y1) * c
        per += math.hypot(x1 - x0, y1 - y0)
    return a / 2, cx / 6, cy / 6, per

def poly_stats(shape):
    parts = list(shape.parts) + [len(shape.points)]
    A = CX = CY = P = 0.0
    for i in range(len(shape.parts)):
        a, cx, cy, per = ring_stats(shape.points[parts[i]:parts[i + 1]])
        A += a; CX += cx; CY += cy; P += per
    # shapefile outer rings are clockwise (negative signed area here)
    return abs(A), CX / A if A else 0, CY / A if A else 0, P

def inside(x, y, shape):
    parts = list(shape.parts) + [len(shape.points)]
    hit = False
    for i in range(len(shape.parts)):
        pts = shape.points[parts[i]:parts[i + 1]]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0:
                hit = not hit
    return hit

big = shapefile.Reader(f"{D}/floodplains1_5_Cantons")
rows, shapes = [], []
CELL = 2000.0
grid = collections.defaultdict(list)
for i, s in enumerate(big.iterShapes()):
    a, cx, cy, p = poly_stats(s)
    rows.append(dict(id=i, area15=a, perim15=p, x=cx, y=cy, area05=0.0, n05=0))
    shapes.append(s)
    x0, y0, x1, y1 = s.bbox
    for gx in range(int(x0 // CELL), int(x1 // CELL) + 1):
        for gy in range(int(y0 // CELL), int(y1 // CELL) + 1):
            grid[(gx, gy)].append(i)
print("1.5 m polygons:", len(rows), flush=True)

small = shapefile.Reader(f"{D}/floodplains0_5_Cantons")
unmatched = 0
for s in small.iterShapes():
    a, cx, cy, _ = poly_stats(s)
    for i in grid.get((int(cx // CELL), int(cy // CELL)), []):
        b = shapes[i].bbox
        if b[0] <= cx <= b[2] and b[1] <= cy <= b[3] and inside(cx, cy, shapes[i]):
            rows[i]["area05"] += a; rows[i]["n05"] += 1
            break
    else:
        unmatched += 1
print("0.5 m polygons not inside a 1.5 m polygon:", unmatched, flush=True)

tr = Transformer.from_crs("EPSG:2056", "EPSG:4326", always_xy=True)
with open(OUT, "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0]) + ["lon", "lat"])
    w.writeheader()
    for r in rows:
        r["lon"], r["lat"] = tr.transform(r["x"], r["y"])
        w.writerow(r)
print("done", flush=True)
