package dev.physicssaber.core.visibility;

import dev.physicssaber.core.collision.Aabb;
import dev.physicssaber.core.geometry.TriMesh;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

/**
 * Surface-limited cutting: which geometry the blade can actually reach.
 * <p>
 * Along a ray from the eye, solid geometry forms runs separated by empty space. The blade enters at the
 * first surface the ray meets and goes through that <b>first solid run</b>, as far as its reach allows.
 * It stops at the run's far side, so geometry behind an air gap is never reached. It also stops at the
 * first obstacle (solid geometry it cannot cut) inside the run. A point is reachable if it lies in that
 * part of the run along its own eye ray.
 * <p>
 * Everything is computed from exact ray/geometry intersections (boxes and triangle meshes), not from
 * block-selection raycasts.
 */
public final class Visibility {
    /** Solids closer than this along the ray count as touching, so they form one run. */
    public static final double JOIN_TOLERANCE = 1e-4;

    private Visibility() {}

    /**
     * The reachable part of the first solid run along a ray.
     *
     * @param tIn       where the ray enters the run
     * @param tEnd      where the blade's progress ends: the run's far side, the first obstacle, or reach
     * @param members   owners of the cuttable stretches the blade passes through, in ray order
     * @param entryNormal outward normal of the surface the ray enters the run through; null if the ray
     *                  starts inside solid geometry
     */
    public record Run(double tIn, double tEnd, List<Object> members, Vector3 entryNormal) {
        public boolean contains(double t) {
            return t >= tIn - JOIN_TOLERANCE && t <= tEnd + JOIN_TOLERANCE;
        }

        /**
         * How far below the visible surface the point at {@code t} along {@code dir} lies, measured
         * along the surface normal (so a slanting look through a one-block wall is still one block
         * deep). Without an entry normal, the distance along the ray is used.
         */
        public double depth(Vector3 dir, double t) {
            double along = Math.max(0, t - tIn);
            if (entryNormal == null) return along;
            return Math.max(0, -dir.dot(entryNormal)) * along;
        }
    }

    /** First solid run along a ray, limited by obstacles and {@code maxT}; null if the ray meets nothing. */
    public static Run firstRun(RaySolids solids, Vector3 origin, Vector3 dir, double maxT) {
        List<SolidInterval> hits = new ArrayList<>();
        solids.collect(origin, dir, maxT, hits);
        return firstRun(hits, maxT);
    }

    public static Run firstRun(List<SolidInterval> hits, double maxT) {
        if (hits.isEmpty()) return null;
        List<SolidInterval> sorted = new ArrayList<>(hits);
        sorted.removeIf(h -> h.tOut() < 0 || h.tIn() > maxT || h.tOut() <= h.tIn());
        if (sorted.isEmpty()) return null;
        sorted.sort(Comparator.comparingDouble(SolidInterval::tIn));
        double tIn = Math.max(0, sorted.get(0).tIn());
        Vector3 entryNormal = sorted.get(0).tIn() > 0 ? sorted.get(0).normalIn() : null;
        double reachEnd = sorted.get(0).tOut();
        double end = Math.min(maxT, reachEnd);
        List<Object> members = new ArrayList<>();
        for (SolidInterval h : sorted) {
            if (h.tIn() > reachEnd + JOIN_TOLERANCE) break; // gap: the run is over
            reachEnd = Math.max(reachEnd, h.tOut());
            if (h.kind() == SolidInterval.OBSTACLE) {
                // The blade stops where the obstacle starts (or at once if the run starts with one).
                end = Math.min(end, Math.max(tIn, h.tIn()));
                break;
            }
            end = Math.min(maxT, reachEnd);
            if (h.owner() != null && h.tIn() <= maxT && !members.contains(h.owner())) members.add(h.owner());
        }
        if (end <= tIn) return new Run(tIn, tIn - 1, List.of(), entryNormal); // blocked at the surface: reaches nothing
        return new Run(tIn, end, members, entryNormal);
    }

    /**
     * Whether {@code point} is reachable by a blade swung from {@code eye} with the given reach. A
     * point exactly on a surface counts.
     */
    public static boolean reachable(RaySolids solids, Vector3 eye, Vector3 point, double reach) {
        return reachable(solids, eye, point, reach, Double.POSITIVE_INFINITY);
    }

    /**
     * Whether {@code point} is exposed to the blade: within reach, inside the first solid run of its own
     * eye ray, and no deeper than {@code depth} below the surface where that ray enters the run
     * (measured along the surface normal, see {@link Run#depth}). With a depth of one block, a
     * three-layer wall is cut in its front layer only.
     */
    public static boolean reachable(RaySolids solids, Vector3 eye, Vector3 point, double reach, double depth) {
        Vector3 d = point.sub(eye);
        double dist = d.length();
        if (dist > reach) return false;
        if (dist < 1e-9) return true;
        Vector3 dir = d.scale(1 / dist);
        Run run = firstRun(solids, eye, dir, Math.min(reach, dist + 1e-3));
        return run != null && run.contains(dist) && run.depth(dir, dist) <= depth + JOIN_TOLERANCE;
    }

    // ------------------------------------------------------------------ exact intersections

    /**
     * Ray/box intersection as {@code {tIn, tOut, entry}}, or null if the ray misses or the box is
     * behind. {@code entry} encodes the face the ray enters through (see {@link #boxEntryNormal}); it
     * is -1 when the ray starts inside the box.
     */
    public static double[] rayBox(Vector3 o, Vector3 d, Aabb b, double maxT) {
        double t0 = 0, t1 = maxT;
        int entryAxis = -1;
        for (int axis = 0; axis < 3; axis++) {
            double origin = o.get(axis), dir = d.get(axis);
            double lo = axis == 0 ? b.minX() : axis == 1 ? b.minY() : b.minZ();
            double hi = axis == 0 ? b.maxX() : axis == 1 ? b.maxY() : b.maxZ();
            if (Math.abs(dir) < 1e-12) {
                if (origin < lo || origin > hi) return null;
                continue;
            }
            double ta = (lo - origin) / dir, tb = (hi - origin) / dir;
            if (ta > tb) { double s = ta; ta = tb; tb = s; }
            if (ta > t0) { t0 = ta; entryAxis = axis; }
            t1 = Math.min(t1, tb);
            if (t0 > t1) return null;
        }
        return new double[]{t0, t1, entryAxis};
    }

    /** Outward normal of the box face a {@link #rayBox} hit entered through, or null if it started inside. */
    public static Vector3 boxEntryNormal(double[] hit, Vector3 d) {
        int axis = (int) hit[2];
        if (axis < 0) return null;
        double s = d.get(axis) > 0 ? -1 : 1;
        return axis == 0 ? new Vector3(s, 0, 0) : axis == 1 ? new Vector3(0, s, 0) : new Vector3(0, 0, s);
    }

    /** A box as a solid interval along a ray, with its entry normal; null if the ray misses it. */
    public static SolidInterval boxInterval(Vector3 o, Vector3 d, Aabb b, double maxT, int kind, Object owner) {
        double[] hit = rayBox(o, d, b, maxT);
        return hit == null ? null : new SolidInterval(hit[0], hit[1], kind, owner, boxEntryNormal(hit, d));
    }

    /**
     * Solid stretches of a ray through a closed triangle mesh placed at {@code position} with
     * {@code orientation} (mesh coordinates are local). Uses the sign of each crossing (entering or
     * leaving) rather than parity, so it stays correct for touching or overlapping shells.
     */
    public static void rayMesh(Vector3 o, Vector3 d, double maxT, TriMesh mesh, Vector3 position, Quaternion orientation,
                               int kind, Object owner, List<SolidInterval> out) {
        Vector3 lo = orientation.inverseRotate(o.sub(position));
        Vector3 ld = orientation.inverseRotate(d);
        List<double[]> crossings = new ArrayList<>(); // {t, +1 entering / -1 leaving, local normal xyz}
        for (int t = 0; t < mesh.triangleCount(); t++) {
            Vector3 a = mesh.corner(t, 0), b = mesh.corner(t, 1), c = mesh.corner(t, 2);
            Vector3 e1 = b.sub(a), e2 = c.sub(a);
            Vector3 p = ld.cross(e2);
            double det = e1.dot(p);
            if (Math.abs(det) < 1e-14) continue;
            double inv = 1 / det;
            Vector3 s = lo.sub(a);
            double u = s.dot(p) * inv;
            if (u < 0 || u > 1) continue;
            Vector3 q = s.cross(e1);
            double v = ld.dot(q) * inv;
            if (v < 0 || u + v > 1) continue;
            double tt = e2.dot(q) * inv;
            if (tt < -1e-9 || tt > maxT + 1e-9) continue;
            // det = -dir . (e1 x e2): positive when the ray meets the outward face head on, so it enters.
            Vector3 n = e1.cross(e2).normalize();
            crossings.add(new double[]{tt, det > 0 ? 1 : -1, n.x(), n.y(), n.z()});
        }
        if (crossings.isEmpty()) return;
        crossings.sort(Comparator.comparingDouble(c -> c[0]));
        // A ray through a shared edge or vertex reports the same crossing on several triangles: keep one.
        List<double[]> unique = new ArrayList<>();
        for (double[] c : crossings) {
            double[] last = unique.isEmpty() ? null : unique.get(unique.size() - 1);
            if (last != null && last[1] == c[1] && Math.abs(last[0] - c[0]) < 1e-9) continue;
            unique.add(c);
        }
        // Starting depth: leaves without entering means the ray starts inside.
        int depth = 0, minDepth = 0;
        for (double[] c : unique) { depth += (int) c[1]; minDepth = Math.min(minDepth, depth); }
        depth = -minDepth;
        double start = depth > 0 ? 0 : Double.NaN;
        Vector3 startNormal = null;
        for (double[] c : unique) {
            int before = depth;
            depth += (int) c[1];
            if (before <= 0 && depth > 0) {
                start = c[0];
                startNormal = orientation.rotate(new Vector3(c[2], c[3], c[4]));
            } else if (before > 0 && depth <= 0 && !Double.isNaN(start)) {
                out.add(new SolidInterval(Math.max(0, start), c[0], kind, owner, startNormal));
                start = Double.NaN;
                startNormal = null;
            }
        }
        if (depth > 0 && !Double.isNaN(start)) out.add(new SolidInterval(Math.max(0, start), maxT, kind, owner, startNormal));
    }
}
