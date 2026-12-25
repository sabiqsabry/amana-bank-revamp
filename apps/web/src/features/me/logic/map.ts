// Abstract map projection: lat/lng into a unit square (percent), uniform scale, centred, with padding. No tiles, no network.
export interface Pt { lat: number; lng: number }
export function makeProjector(points: Pt[], pad = 0.14) {
  const lats = points.map((p) => p.lat), lngs = points.map((p) => p.lng);
  const minLat = Math.min(...lats), maxLat = Math.max(...lats), minLng = Math.min(...lngs), maxLng = Math.max(...lngs);
  const span = Math.max(maxLat - minLat, maxLng - minLng, 1e-6);
  const cLat = (minLat + maxLat) / 2, cLng = (minLng + maxLng) / 2;
  const k = (1 - 2 * pad) * 100 / span;
  return (p: Pt) => ({ x: 50 + (p.lng - cLng) * k, y: 50 - (p.lat - cLat) * k });
}

/** Schematic de-clutter: pins closer than `minDist` (percent of the box) are pushed apart so each stays tappable. Order-stable. */
export function spread(pts: { x: number; y: number }[], minDist = 15, lo = 8, hi = 92): { x: number; y: number }[] {
  const p = pts.map((q) => ({ ...q }));
  for (let it = 0; it < 80; it++) {
    let moved = false;
    for (let i = 0; i < p.length; i++) for (let j = i + 1; j < p.length; j++) {
      let dx = p[j]!.x - p[i]!.x, dy = p[j]!.y - p[i]!.y; let d = Math.hypot(dx, dy);
      if (d >= minDist) continue;
      if (d < 1e-6) { dx = 1; dy = 0; d = 1; }
      const push = (minDist - d) / 2 + 0.01; const ux = dx / d, uy = dy / d;
      p[i]!.x -= ux * push; p[i]!.y -= uy * push; p[j]!.x += ux * push; p[j]!.y += uy * push; moved = true;
    }
    for (const q of p) { q.x = Math.min(hi, Math.max(lo, q.x)); q.y = Math.min(hi, Math.max(lo, q.y)); }
    if (!moved) break;
  }
  return p;
}
