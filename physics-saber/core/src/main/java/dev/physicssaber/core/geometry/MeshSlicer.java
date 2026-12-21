package dev.physicssaber.core.geometry;

import dev.physicssaber.core.math.Vector3;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Splits a closed, welded triangle mesh by a plane into a positive and a negative half, and closes
 * each half with a triangulated cap on the cut plane.
 *
 * <h2>Algorithm</h2>
 * <ol>
 *   <li>Classify every vertex by signed distance; distances within {@code epsilon} snap to exactly
 *       zero and are treated as "positive" (symbolic perturbation), which removes every on-plane
 *       special case while keeping the topology consistent.</li>
 *   <li>Each triangle that straddles the plane is split into a positive and a negative polygon.
 *       Edge intersection points are cached per undirected edge and computed in a canonical
 *       direction, so neighbouring triangles share the exact same new vertex (watertightness).
 *       An intersection at a zero-distance vertex re-uses that vertex.</li>
 *   <li>Every split triangle contributes one directed cut segment. Segments are oriented so the
 *       positive half's cap traverses them as the reverse of the half's open boundary; opposite
 *       duplicate segments cancel. Segments are chained into closed loops.</li>
 *   <li>Loops are projected into a 2D frame on the plane and triangulated with holes
 *       ({@link PolygonTriangulator}). The positive cap faces {@code -normal}; the negative cap is
 *       the same triangulation with reversed winding.</li>
 * </ol>
 * The halves are returned as single meshes; use {@link ConnectedComponents} to split them into
 * disconnected pieces.
 */
public final class MeshSlicer {
    public static final double DEFAULT_EPSILON = 1e-7;

    private MeshSlicer() {}

    public record Result(TriMesh positive, TriMesh negative, boolean intersected, boolean capDegenerate) {}

    public static Result slice(TriMesh mesh, Plane plane, int capSurface) {
        return slice(mesh, plane, capSurface, DEFAULT_EPSILON);
    }

    public static Result slice(TriMesh mesh, Plane plane, int capSurface, double epsilon) {
        int nv = mesh.vertexCount();
        double[] dist = new double[nv];
        boolean anyPos = false, anyNeg = false;
        for (int i = 0; i < nv; i++) {
            double d = plane.signedDistance(mesh.x(i), mesh.y(i), mesh.z(i));
            if (Math.abs(d) < epsilon) d = 0;
            dist[i] = d;
            if (d > 0) anyPos = true;
            if (d < 0) anyNeg = true;
        }
        if (!anyNeg) return new Result(mesh, TriMesh.EMPTY, false, false);
        if (!anyPos) return new Result(TriMesh.EMPTY, mesh, false, false);

        // Shared output vertex space: original vertices followed by intersection vertices.
        TriMeshBuilder out = new TriMeshBuilder(false);
        for (int i = 0; i < nv; i++) out.addVertex(mesh.x(i), mesh.y(i), mesh.z(i));
        Map<Long, Integer> edgeCache = new HashMap<>();
        List<Tri> posTris = new ArrayList<>();
        List<Tri> negTris = new ArrayList<>();
        List<long[]> segments = new ArrayList<>(); // positive-cap segments {from, to}

        int[] polyPosIdx = new int[4], polyNegIdx = new int[4];
        float[] polyPosUv = new float[8], polyNegUv = new float[8];
        for (int t = 0; t < mesh.triangleCount(); t++) {
            int[] v = {mesh.index(t, 0), mesh.index(t, 1), mesh.index(t, 2)};
            boolean[] pos = {dist[v[0]] >= 0, dist[v[1]] >= 0, dist[v[2]] >= 0};
            int surface = mesh.surface(t);
            if (pos[0] == pos[1] && pos[1] == pos[2]) {
                (pos[0] ? posTris : negTris).add(Tri.copyOf(mesh, t));
                continue;
            }
            int np = 0, nn = 0;
            int pIn = -1, pOut = -1;
            for (int k = 0; k < 3; k++) {
                int a = v[k], b = v[(k + 1) % 3];
                float ua = mesh.u(t, k), va = mesh.v(t, k);
                if (pos[k]) { polyPosIdx[np] = a; polyPosUv[np * 2] = ua; polyPosUv[np * 2 + 1] = va; np++; }
                else { polyNegIdx[nn] = a; polyNegUv[nn * 2] = ua; polyNegUv[nn * 2 + 1] = va; nn++; }
                if (pos[k] != pos[(k + 1) % 3]) {
                    int x = intersection(out, edgeCache, mesh, dist, a, b);
                    double ta = edgeParameter(dist[a], dist[b]);
                    float ub = mesh.u(t, (k + 1) % 3), vb = mesh.v(t, (k + 1) % 3);
                    float ux = (float) (ua + (ub - ua) * ta), vx = (float) (va + (vb - va) * ta);
                    polyPosIdx[np] = x; polyPosUv[np * 2] = ux; polyPosUv[np * 2 + 1] = vx; np++;
                    polyNegIdx[nn] = x; polyNegUv[nn * 2] = ux; polyNegUv[nn * 2 + 1] = vx; nn++;
                    if (pos[k]) pOut = x; else pIn = x;
                }
            }
            fan(posTris, polyPosIdx, polyPosUv, np, surface);
            fan(negTris, polyNegIdx, polyNegUv, nn, surface);
            if (pIn != pOut) segments.add(new long[]{pIn, pOut});
        }

        // Cap loops for the positive half.
        CapBuilder cap = new CapBuilder(out, plane, segments);
        List<int[]> capTris = cap.triangulate();
        boolean degenerate = cap.degenerate;

        TriMesh positive = assemble(out, posTris, capTris, cap, false, capSurface);
        TriMesh negative = assemble(out, negTris, capTris, cap, true, capSurface);
        return new Result(positive, negative, true, degenerate);
    }

    /** Parameter of the crossing along edge a to b, measured from a. */
    private static double edgeParameter(double da, double db) {
        if (da == 0) return 0;
        if (db == 0) return 1;
        return da / (da - db);
    }

    private static int intersection(TriMeshBuilder out, Map<Long, Integer> cache, TriMesh mesh, double[] dist, int a, int b) {
        if (dist[a] == 0) return a;
        if (dist[b] == 0) return b;
        int lo = Math.min(a, b), hi = Math.max(a, b);
        long key = ((long) lo << 32) | (hi & 0xFFFFFFFFL);
        Integer cached = cache.get(key);
        if (cached != null) return cached;
        double t = dist[lo] / (dist[lo] - dist[hi]);
        int idx = out.addVertex(
                mesh.x(lo) + (mesh.x(hi) - mesh.x(lo)) * t,
                mesh.y(lo) + (mesh.y(hi) - mesh.y(lo)) * t,
                mesh.z(lo) + (mesh.z(hi) - mesh.z(lo)) * t);
        cache.put(key, idx);
        return idx;
    }

    private static void fan(List<Tri> dst, int[] idx, float[] uv, int n, int surface) {
        for (int i = 1; i + 1 < n; i++) {
            int a = idx[0], b = idx[i], c = idx[i + 1];
            if (a == b || b == c || a == c) continue; // degenerate: crossing re-used an on-plane vertex
            dst.add(new Tri(a, b, c, uv[0], uv[1], uv[i * 2], uv[i * 2 + 1], uv[(i + 1) * 2], uv[(i + 1) * 2 + 1], surface));
        }
    }

    private static TriMesh assemble(TriMeshBuilder verts, List<Tri> tris, List<int[]> capTris, CapBuilder cap,
                                    boolean reverseCap, int capSurface) {
        if (tris.isEmpty()) return TriMesh.EMPTY;
        TriMeshBuilder b = new TriMeshBuilder(false);
        for (int i = 0; i < verts.vertexCount(); i++) b.addVertex(verts.x(i), verts.y(i), verts.z(i));
        for (Tri t : tris) b.addTriangle(t.a, t.b, t.c, t.u0, t.v0, t.u1, t.v1, t.u2, t.v2, t.surface);
        for (int[] ct : capTris) {
            int a = ct[0], bb = reverseCap ? ct[2] : ct[1], c = reverseCap ? ct[1] : ct[2];
            float[] ua = cap.uv(a), ub = cap.uv(bb), uc = cap.uv(c);
            b.addTriangle(a, bb, c, ua[0], ua[1], ub[0], ub[1], uc[0], uc[1], capSurface);
        }
        return b.build().compact();
    }

    private record Tri(int a, int b, int c, float u0, float v0, float u1, float v1, float u2, float v2, int surface) {
        static Tri copyOf(TriMesh m, int t) {
            return new Tri(m.index(t, 0), m.index(t, 1), m.index(t, 2), m.u(t, 0), m.v(t, 0), m.u(t, 1), m.v(t, 1),
                    m.u(t, 2), m.v(t, 2), m.surface(t));
        }
    }

    /** Chains cut segments into loops, projects them onto the plane and triangulates them. */
    private static final class CapBuilder {
        final TriMeshBuilder verts;
        final Vector3 axisU, axisV;
        final List<long[]> segments;
        final Map<Integer, float[]> uvs = new HashMap<>();
        boolean degenerate;

        CapBuilder(TriMeshBuilder verts, Plane plane, List<long[]> segments) {
            this.verts = verts;
            this.segments = segments;
            // Frame (U, V) with U x V = -normal, i.e. counter-clockwise as seen from outside the positive half.
            Vector3 capNormal = plane.normal().negate();
            this.axisU = capNormal.anyPerpendicular();
            this.axisV = capNormal.cross(axisU).normalize();
        }

        List<int[]> triangulate() {
            // Net count per directed edge: a segment and its reverse (a face lying in the plane) cancel out.
            Map<Long, Integer> count = new HashMap<>();
            for (long[] s : segments) count.merge(edgeKey(s[0], s[1]), 1, Integer::sum);
            Map<Integer, List<Integer>> next = new HashMap<>();
            int live = 0;
            for (Map.Entry<Long, Integer> e : count.entrySet()) {
                int a = (int) (e.getKey() >>> 32), b = (int) (long) e.getKey();
                int net = e.getValue() - count.getOrDefault(edgeKey(b, a), 0);
                for (int i = 0; i < net; i++) {
                    next.computeIfAbsent(a, k -> new ArrayList<>()).add(b);
                    live++;
                }
            }
            List<PolygonTriangulator.Loop> loops = new ArrayList<>();
            double minU = Double.POSITIVE_INFINITY, minV = Double.POSITIVE_INFINITY;
            double maxU = Double.NEGATIVE_INFINITY, maxV = Double.NEGATIVE_INFINITY;
            int consumed = 0;
            while (consumed < live) {
                Integer start = null;
                for (Map.Entry<Integer, List<Integer>> e : next.entrySet()) {
                    if (!e.getValue().isEmpty()) { start = e.getKey(); break; }
                }
                if (start == null) break;
                List<Integer> chain = new ArrayList<>();
                int cur = start;
                boolean closed = false;
                while (true) {
                    List<Integer> outs = next.get(cur);
                    if (outs == null || outs.isEmpty()) break;
                    chain.add(cur);
                    cur = outs.remove(outs.size() - 1);
                    consumed++;
                    if (cur == start) { closed = true; break; }
                }
                if (!closed) { degenerate = true; continue; } // open boundary: input mesh not closed
                int n = chain.size();
                int[] ids = new int[n];
                double[] xs = new double[n], ys = new double[n];
                for (int i = 0; i < n; i++) {
                    int id = chain.get(i);
                    Vector3 p = new Vector3(verts.x(id), verts.y(id), verts.z(id));
                    ids[i] = id;
                    xs[i] = p.dot(axisU);
                    ys[i] = p.dot(axisV);
                    minU = Math.min(minU, xs[i]); maxU = Math.max(maxU, xs[i]);
                    minV = Math.min(minV, ys[i]); maxV = Math.max(maxV, ys[i]);
                }
                loops.add(new PolygonTriangulator.Loop(ids, xs, ys));
            }
            // Planar UVs for the cap: one texture span covers max(extent, 1) units, so UVs stay in 0..1.
            double span = Math.max(1.0, Math.max(maxU - minU, maxV - minV));
            for (PolygonTriangulator.Loop l : loops) {
                for (int i = 0; i < l.size(); i++) {
                    uvs.put(l.ids()[i], new float[]{(float) ((l.xs()[i] - minU) / span), (float) ((l.ys()[i] - minV) / span)});
                }
            }
            PolygonTriangulator.Result r = PolygonTriangulator.triangulate(loops);
            if (r.degenerate()) degenerate = true;
            return r.triangles();
        }

        float[] uv(int id) {
            float[] uv = uvs.get(id);
            return uv != null ? uv : new float[]{0, 0};
        }

        private static long edgeKey(long a, long b) { return (a << 32) | (b & 0xFFFFFFFFL); }
    }
}
