package dev.physicssaber.core.geometry;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Triangulates planar polygons with holes (2D) by bridging holes into their outer boundary and then
 * ear clipping. Input loops are lists of vertex ids with 2D coordinates; outer loops must be
 * counter-clockwise and holes clockwise. Output triangles are counter-clockwise.
 * <p>
 * Complexity is O(n^2)-O(n^3) in the loop size, which is fine for cut caps (tens to a few hundred
 * vertices). Degenerate input never causes an infinite loop: if no valid ear can be found, the
 * least-bad vertex is clipped and {@link Result#degenerate} is set.
 */
public final class PolygonTriangulator {
    private PolygonTriangulator() {}

    /** A closed loop: {@code ids[i]} is an opaque vertex id with planar coordinates {@code (xs[i], ys[i])}. */
    public record Loop(int[] ids, double[] xs, double[] ys) {
        public int size() { return ids.length; }

        public double signedArea() {
            double a = 0;
            for (int i = 0, j = ids.length - 1; i < ids.length; j = i++) a += xs[j] * ys[i] - xs[i] * ys[j];
            return a * 0.5;
        }
    }

    public record Result(List<int[]> triangles, boolean degenerate) {}

    /** Triangulates a set of loops: counter-clockwise loops are outer boundaries, clockwise ones holes. */
    public static Result triangulate(List<Loop> input) {
        // Collinear boundary vertices are removed before triangulation (ear clipping cannot clip them
        // without creating zero-area triangles) and stitched back in afterwards, so that the result
        // shares every boundary vertex with the neighbouring geometry (no T-junctions, watertight).
        Map<Long, List<Integer>> removedOnEdge = new HashMap<>();
        List<Loop> loops = new ArrayList<>();
        for (Loop l : input) loops.add(simplify(l, removedOnEdge));
        List<Loop> outers = new ArrayList<>();
        List<Loop> holes = new ArrayList<>();
        for (Loop l : loops) {
            double a = l.signedArea();
            if (l.size() < 3 || Math.abs(a) < 1e-14) continue;
            (a > 0 ? outers : holes).add(l);
        }
        // Assign each hole to the smallest outer that contains it.
        List<List<Loop>> holesOf = new ArrayList<>();
        for (int i = 0; i < outers.size(); i++) holesOf.add(new ArrayList<>());
        boolean degenerate = false;
        for (Loop h : holes) {
            int best = -1;
            double bestArea = Double.POSITIVE_INFINITY;
            double px = h.xs[0], py = h.ys[0];
            for (int i = 0; i < outers.size(); i++) {
                Loop o = outers.get(i);
                double area = o.signedArea();
                if (area < bestArea && contains(o, px, py)) {
                    best = i;
                    bestArea = area;
                }
            }
            if (best >= 0) holesOf.get(best).add(h);
            else degenerate = true; // orphan hole: open/invalid input, ignored
        }
        List<int[]> tris = new ArrayList<>();
        for (int i = 0; i < outers.size(); i++) {
            Poly poly = Poly.of(outers.get(i));
            List<Loop> hs = new ArrayList<>(holesOf.get(i));
            hs.sort(Comparator.comparingDouble((Loop l) -> maxX(l)).reversed());
            for (Loop h : hs) {
                if (!poly.bridge(h)) degenerate = true;
            }
            if (!poly.earClip(tris)) degenerate = true;
        }
        if (!removedOnEdge.isEmpty()) tris = stitch(tris, removedOnEdge);
        return new Result(tris, degenerate);
    }

    private static long edgeKey(int a, int b) { return ((long) a << 32) | (b & 0xFFFFFFFFL); }

    /** Removes (near-)collinear vertices, recording them per remaining directed edge in boundary order. */
    private static Loop simplify(Loop l, Map<Long, List<Integer>> removedOnEdge) {
        int n = l.size();
        if (n < 4) return l;
        boolean[] keep = new boolean[n];
        int kept = 0;
        for (int i = 0; i < n; i++) {
            int p = (i + n - 1) % n, q = (i + 1) % n;
            double ax = l.xs[p], ay = l.ys[p], bx = l.xs[i], by = l.ys[i], cx = l.xs[q], cy = l.ys[q];
            double e1 = Math.hypot(bx - ax, by - ay), e2 = Math.hypot(cx - bx, cy - by);
            double cr = cross(ax, ay, bx, by, cx, cy);
            // Collinear and continuing forwards (not a spike folding back on itself).
            boolean collinear = Math.abs(cr) <= 1e-9 * e1 * e2 && ((bx - ax) * (cx - bx) + (by - ay) * (cy - by)) > 0;
            keep[i] = !collinear || e1 == 0 || e2 == 0;
            if (keep[i]) kept++;
        }
        if (kept < 3 || kept == n) return l;
        int[] ids = new int[kept];
        double[] xs = new double[kept], ys = new double[kept];
        int first = 0;
        while (!keep[first]) first++;
        int k = 0;
        List<Integer> pending = new ArrayList<>();
        int prevKept = -1;
        for (int step = 0; step <= n; step++) {
            int i = (first + step) % n;
            if (!keep[i]) {
                pending.add(l.ids[i]);
                continue;
            }
            if (prevKept >= 0 && !pending.isEmpty()) {
                removedOnEdge.put(edgeKey(l.ids[prevKept], l.ids[i]), pending);
                pending = new ArrayList<>();
            }
            if (step == n) break;
            ids[k] = l.ids[i];
            xs[k] = l.xs[i];
            ys[k] = l.ys[i];
            k++;
            prevKept = i;
        }
        return new Loop(ids, xs, ys);
    }

    /** Splits each triangle owning a simplified boundary edge into a fan through the removed vertices. */
    private static List<int[]> stitch(List<int[]> tris, Map<Long, List<Integer>> removedOnEdge) {
        List<int[]> out = new ArrayList<>();
        java.util.ArrayDeque<int[]> work = new java.util.ArrayDeque<>(tris);
        while (!work.isEmpty()) {
            int[] t = work.poll();
            boolean split = false;
            for (int e = 0; e < 3 && !split; e++) {
                int u = t[e], v = t[(e + 1) % 3], w = t[(e + 2) % 3];
                List<Integer> mid = removedOnEdge.remove(edgeKey(u, v));
                if (mid == null) continue;
                int prev = u;
                for (int m : mid) {
                    work.add(new int[]{prev, m, w});
                    prev = m;
                }
                work.add(new int[]{prev, v, w});
                split = true;
            }
            if (!split) out.add(t);
        }
        return out;
    }

    private static double maxX(Loop l) {
        double m = Double.NEGATIVE_INFINITY;
        for (double x : l.xs) m = Math.max(m, x);
        return m;
    }

    static boolean contains(Loop l, double px, double py) {
        boolean in = false;
        for (int i = 0, j = l.size() - 1; i < l.size(); j = i++) {
            double xi = l.xs[i], yi = l.ys[i], xj = l.xs[j], yj = l.ys[j];
            if ((yi > py) != (yj > py) && px < (xj - xi) * (py - yi) / (yj - yi) + xi) in = !in;
        }
        return in;
    }

    static double cross(double ax, double ay, double bx, double by, double cx, double cy) {
        return (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
    }

    /** Mutable polygon as parallel lists. */
    private static final class Poly {
        final List<Integer> ids = new ArrayList<>();
        final List<Double> xs = new ArrayList<>();
        final List<Double> ys = new ArrayList<>();

        static Poly of(Loop l) {
            Poly p = new Poly();
            for (int i = 0; i < l.size(); i++) p.add(l.ids[i], l.xs[i], l.ys[i]);
            return p;
        }

        void add(int id, double x, double y) {
            ids.add(id);
            xs.add(x);
            ys.add(y);
        }

        int size() { return ids.size(); }

        /**
         * Connects a (clockwise) hole into this polygon with a pair of coincident bridge edges, using
         * the rightmost hole vertex and a mutually visible polygon vertex (Eberly, "Triangulation by Ear Clipping").
         */
        boolean bridge(Loop hole) {
            int hm = 0;
            for (int i = 1; i < hole.size(); i++) if (hole.xs[i] > hole.xs[hm]) hm = i;
            double mx = hole.xs[hm], my = hole.ys[hm];
            // Ray M + t(1,0): find the closest intersected edge.
            int n = size();
            double bestT = Double.POSITIVE_INFINITY;
            int bestVertex = -1;
            double ix = 0, iy = 0;
            for (int i = 0; i < n; i++) {
                int j = (i + 1) % n;
                double ax = xs.get(i), ay = ys.get(i), bx = xs.get(j), by = ys.get(j);
                if ((ay > my) == (by > my) && !(ay == my || by == my)) continue;
                if (ay == by) {
                    if (ay != my) continue;
                    // Horizontal edge on the ray: take the nearer endpoint to the right.
                    for (int k : new int[]{i, j}) {
                        double t = xs.get(k) - mx;
                        if (t >= 0 && t < bestT) { bestT = t; bestVertex = k; ix = xs.get(k); iy = my; }
                    }
                    continue;
                }
                double t = ax + (my - ay) * (bx - ax) / (by - ay) - mx;
                if (t < 0 || t >= bestT) continue;
                bestT = t;
                ix = mx + t;
                iy = my;
                // Candidate P = edge endpoint with max x.
                bestVertex = ax > bx ? i : j;
            }
            if (bestVertex < 0) return false;
            // If any reflex polygon vertex lies inside triangle (M, I, P), choose the one with the smallest angle to the ray.
            double px = xs.get(bestVertex), py = ys.get(bestVertex);
            if (!(px == ix && py == iy)) {
                double bestAngle = Double.POSITIVE_INFINITY;
                int chosen = bestVertex;
                for (int k = 0; k < n; k++) {
                    double kx = xs.get(k), ky = ys.get(k);
                    if (k == bestVertex) continue;
                    if (!isReflex(k)) continue;
                    if (pointInTriangle(kx, ky, mx, my, ix, iy, px, py) || pointInTriangle(kx, ky, mx, my, px, py, ix, iy)) {
                        double angle = Math.abs(Math.atan2(ky - my, kx - mx));
                        double dist = (kx - mx) * (kx - mx) + (ky - my) * (ky - my);
                        if (angle < bestAngle - 1e-12 || (Math.abs(angle - bestAngle) <= 1e-12 && dist < distSq(chosen, mx, my))) {
                            bestAngle = angle;
                            chosen = k;
                        }
                    }
                }
                bestVertex = chosen;
            }
            // Splice: ... P, M, hole..., M, P, ...
            List<Integer> nIds = new ArrayList<>();
            List<Double> nXs = new ArrayList<>(), nYs = new ArrayList<>();
            for (int i = 0; i <= bestVertex; i++) { nIds.add(ids.get(i)); nXs.add(xs.get(i)); nYs.add(ys.get(i)); }
            for (int k = 0; k <= hole.size(); k++) {
                int h = (hm + k) % hole.size();
                nIds.add(hole.ids[h]); nXs.add(hole.xs[h]); nYs.add(hole.ys[h]);
            }
            nIds.add(ids.get(bestVertex)); nXs.add(xs.get(bestVertex)); nYs.add(ys.get(bestVertex));
            for (int i = bestVertex + 1; i < n; i++) { nIds.add(ids.get(i)); nXs.add(xs.get(i)); nYs.add(ys.get(i)); }
            ids.clear(); ids.addAll(nIds);
            xs.clear(); xs.addAll(nXs);
            ys.clear(); ys.addAll(nYs);
            return true;
        }

        private double distSq(int k, double x, double y) {
            double dx = xs.get(k) - x, dy = ys.get(k) - y;
            return dx * dx + dy * dy;
        }

        private boolean isReflex(int k) {
            int n = size();
            int p = (k + n - 1) % n, q = (k + 1) % n;
            return cross(xs.get(p), ys.get(p), xs.get(k), ys.get(k), xs.get(q), ys.get(q)) <= 0;
        }

        boolean earClip(List<int[]> out) {
            boolean clean = true;
            List<Integer> idx = new ArrayList<>();
            for (int i = 0; i < size(); i++) idx.add(i);
            int guard = 0;
            while (idx.size() > 3 && guard++ < 100_000) {
                int n = idx.size();
                int ear = -1;
                double fallbackScore = Double.NEGATIVE_INFINITY;
                int fallback = -1;
                for (int i = 0; i < n; i++) {
                    int a = idx.get((i + n - 1) % n), b = idx.get(i), c = idx.get((i + 1) % n);
                    double ax = xs.get(a), ay = ys.get(a), bx = xs.get(b), by = ys.get(b), cx = xs.get(c), cy = ys.get(c);
                    double cr = cross(ax, ay, bx, by, cx, cy);
                    if (cr > fallbackScore) { fallbackScore = cr; fallback = i; }
                    if (cr <= 1e-14) continue; // reflex or degenerate
                    boolean blocked = false;
                    for (int j = 0; j < n && !blocked; j++) {
                        int p = idx.get(j);
                        if (p == a || p == b || p == c) continue;
                        double px = xs.get(p), py = ys.get(p);
                        // Duplicate positions created by hole bridges do not block an ear.
                        if ((px == ax && py == ay) || (px == bx && py == by) || (px == cx && py == cy)) continue;
                        if (pointInTriangle(px, py, ax, ay, bx, by, cx, cy)) blocked = true;
                    }
                    if (!blocked) { ear = i; break; }
                }
                if (ear < 0) {
                    // Collinear-only leftovers are harmless; anything else means bad input.
                    if (fallbackScore > 1e-12) clean = false;
                    ear = fallback;
                }
                int a = idx.get((ear + n - 1) % n), b = idx.get(ear), c = idx.get((ear + 1) % n);
                emit(out, a, b, c);
                idx.remove(ear);
            }
            if (idx.size() == 3) emit(out, idx.get(0), idx.get(1), idx.get(2));
            return clean;
        }

        private void emit(List<int[]> out, int a, int b, int c) {
            // Zero-area triangles with distinct ids are kept: dropping them would open the surface.
            if (ids.get(a).equals(ids.get(b)) || ids.get(b).equals(ids.get(c)) || ids.get(a).equals(ids.get(c))) return;
            out.add(new int[]{ids.get(a), ids.get(b), ids.get(c)});
        }
    }

    static boolean pointInTriangle(double px, double py, double ax, double ay, double bx, double by, double cx, double cy) {
        double d1 = cross(ax, ay, bx, by, px, py);
        double d2 = cross(bx, by, cx, cy, px, py);
        double d3 = cross(cx, cy, ax, ay, px, py);
        boolean hasNeg = d1 < 0 || d2 < 0 || d3 < 0;
        boolean hasPos = d1 > 0 || d2 > 0 || d3 > 0;
        return !(hasNeg && hasPos);
    }
}
