package dev.physicssaber.core.collision;

import dev.physicssaber.core.math.Vector3;

import java.util.ArrayList;
import java.util.List;

/**
 * Convex collision hull in body-local coordinates: vertex list plus outward face planes
 * ({@code normal . p <= offset} inside).
 * <p>
 * <b>Collision simplification.</b> Render meshes can be arbitrarily detailed; the physics only sees
 * this hull. Inputs with more than {@code maxVertices} points are reduced to their support points
 * along a fixed set of well-spread directions (a k-DOP style approximation), so the collision
 * cost of a fragment is bounded regardless of its render complexity. Non-convex fragments are
 * approximated by their hull (a known limitation; convex decomposition is future work).
 */
public final class ConvexHull {
    public static final int DEFAULT_MAX_VERTICES = 48;

    private final Vector3[] vertices;
    private final Vector3[] normals;
    private final double[] offsets;
    private final double radius; // max |v|, for cheap bounds

    private ConvexHull(Vector3[] vertices, Vector3[] normals, double[] offsets) {
        this.vertices = vertices;
        this.normals = normals;
        this.offsets = offsets;
        double r = 0;
        for (Vector3 v : vertices) r = Math.max(r, v.length());
        this.radius = r;
    }

    public Vector3[] vertices() { return vertices; }
    public Vector3[] normals() { return normals; }
    public double[] offsets() { return offsets; }
    public double radius() { return radius; }

    public static ConvexHull box(Vector3 halfExtents) {
        List<Vector3> pts = new ArrayList<>();
        for (int i = 0; i < 8; i++) {
            pts.add(new Vector3((i & 1) == 0 ? -halfExtents.x() : halfExtents.x(),
                    (i & 2) == 0 ? -halfExtents.y() : halfExtents.y(),
                    (i & 4) == 0 ? -halfExtents.z() : halfExtents.z()));
        }
        return build(pts, 8);
    }

    public static ConvexHull build(List<Vector3> points, int maxVertices) {
        List<Vector3> pts = dedupe(points);
        if (pts.size() > maxVertices) pts = reduce(pts, maxVertices);
        double scale = 0;
        for (Vector3 p : pts) scale = Math.max(scale, p.length());
        double tol = Math.max(1e-9, scale * 1e-7);

        List<Vector3> normals = new ArrayList<>();
        List<Double> offsets = new ArrayList<>();
        int n = pts.size();
        // Brute-force face planes: a triple spans a face plane iff all points lie on one side.
        // O(n^4) but n <= maxVertices and this runs once per fragment.
        for (int i = 0; i < n; i++) {
            for (int j = i + 1; j < n; j++) {
                for (int k = j + 1; k < n; k++) {
                    Vector3 a = pts.get(i);
                    Vector3 nrm = pts.get(j).sub(a).cross(pts.get(k).sub(a));
                    double len = nrm.length();
                    if (len < tol * Math.max(scale, 1e-3)) continue;
                    nrm = nrm.scale(1.0 / len);
                    double d = nrm.dot(a);
                    double maxSide = Double.NEGATIVE_INFINITY, minSide = Double.POSITIVE_INFINITY;
                    for (Vector3 p : pts) {
                        double s = nrm.dot(p) - d;
                        maxSide = Math.max(maxSide, s);
                        minSide = Math.min(minSide, s);
                        if (maxSide > tol && minSide < -tol) break;
                    }
                    if (maxSide <= tol) addPlane(normals, offsets, nrm, d, tol);
                    else if (minSide >= -tol) addPlane(normals, offsets, nrm.negate(), -d, tol);
                }
            }
        }
        if (normals.size() < 4) {
            // Flat or degenerate input: fall back to its bounding box (thickened slightly).
            Vector3 min = pts.get(0), max = pts.get(0);
            for (Vector3 p : pts) { min = min.min(p); max = max.max(p); }
            Vector3 half = max.sub(min).scale(0.5).max(new Vector3(0.01, 0.01, 0.01));
            Vector3 c = min.add(max).scale(0.5);
            ConvexHull b = box(half);
            Vector3[] verts = new Vector3[8];
            for (int i = 0; i < 8; i++) verts[i] = b.vertices[i].add(c);
            double[] offs = b.offsets.clone();
            for (int i = 0; i < offs.length; i++) offs[i] += b.normals[i].dot(c);
            return new ConvexHull(verts, b.normals, offs);
        }
        // Keep only points on at least three distinct planes (true corners).
        List<Vector3> corners = new ArrayList<>();
        for (Vector3 p : pts) {
            int on = 0;
            for (int f = 0; f < normals.size(); f++) if (Math.abs(normals.get(f).dot(p) - offsets.get(f)) <= tol * 10) on++;
            if (on >= 3) corners.add(p);
        }
        double[] offs = new double[offsets.size()];
        for (int i = 0; i < offs.length; i++) offs[i] = offsets.get(i);
        return new ConvexHull(corners.toArray(new Vector3[0]), normals.toArray(new Vector3[0]), offs);
    }

    private static void addPlane(List<Vector3> normals, List<Double> offsets, Vector3 n, double d, double tol) {
        for (int i = 0; i < normals.size(); i++) {
            if (normals.get(i).dot(n) > 1 - 1e-9 && Math.abs(offsets.get(i) - d) <= tol * 10) return;
        }
        normals.add(n);
        offsets.add(d);
    }

    private static List<Vector3> dedupe(List<Vector3> points) {
        List<Vector3> out = new ArrayList<>();
        outer:
        for (Vector3 p : points) {
            for (Vector3 q : out) if (p.sub(q).lengthSquared() < 1e-14) continue outer;
            out.add(p);
        }
        return out;
    }

    /** Keeps the support points along a Fibonacci-sphere direction set. */
    private static List<Vector3> reduce(List<Vector3> pts, int maxVertices) {
        List<Vector3> out = new ArrayList<>();
        int dirs = maxVertices * 2;
        double golden = Math.PI * (3 - Math.sqrt(5));
        for (int i = 0; i < dirs && out.size() < maxVertices; i++) {
            double y = 1 - (i + 0.5) * 2.0 / dirs;
            double r = Math.sqrt(1 - y * y);
            Vector3 dir = new Vector3(Math.cos(golden * i) * r, y, Math.sin(golden * i) * r);
            Vector3 best = pts.get(0);
            double bestDot = Double.NEGATIVE_INFINITY;
            for (Vector3 p : pts) {
                double d = p.dot(dir);
                if (d > bestDot) { bestDot = d; best = p; }
            }
            if (!out.contains(best)) out.add(best);
        }
        return out;
    }

    /** Point-containment depth: min over faces of (offset - n.p); positive = inside. Returns face index via out[0]. */
    public static double depthInside(Vector3[] worldNormals, double[] worldOffsets, Vector3 p, int[] faceOut) {
        double best = Double.POSITIVE_INFINITY;
        int face = -1;
        for (int f = 0; f < worldNormals.length; f++) {
            double d = worldOffsets[f] - worldNormals[f].dot(p);
            if (d < best) { best = d; face = f; }
        }
        if (faceOut != null) faceOut[0] = face;
        return best;
    }
}
