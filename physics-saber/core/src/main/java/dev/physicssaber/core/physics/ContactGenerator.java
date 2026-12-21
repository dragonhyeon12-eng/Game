package dev.physicssaber.core.physics;

import dev.physicssaber.core.collision.Aabb;
import dev.physicssaber.core.collision.ConvexHull;
import dev.physicssaber.core.math.Vector3;

import java.util.ArrayList;
import java.util.List;

/**
 * Narrow-phase contact generation.
 * <ul>
 *   <li><b>Body vs world:</b> hull vertices against the union of world boxes. The push-out direction
 *       is the box face of least penetration whose outside neighbour is free, which avoids snagging
 *       on internal seams between adjacent blocks. Box corners/edge midpoints that poke into the hull
 *       add contacts for edge-on-face situations (e.g. a fragment balanced on a block edge).</li>
 *   <li><b>Body vs body:</b> separating-axis test over both hulls' face normals for the contact
 *       normal, then vertices of each hull inside the other as contact points, with a deepest-point
 *       fallback for edge-edge crossings.</li>
 * </ul>
 * Contacts are generated within a speculative margin (negative depth) so the solver can stop
 * approaching bodies before they penetrate.
 */
final class ContactGenerator {
    private ContactGenerator() {}

    private static final double PUSH_EPS = 1e-4;

    static void bodyVsWorld(RigidBody body, List<Aabb> boxes, double margin, int maxContacts, List<Contact> out) {
        if (boxes.isEmpty()) return;
        List<Contact> found = new ArrayList<>();
        // 1. Hull vertices inside (or within margin of) world boxes.
        for (Vector3 p : body.worldVertices) {
            Contact best = null;
            for (Aabb box : boxes) {
                Aabb grown = box.inflate(margin);
                if (!grown.containsStrict(p, 0)) continue;
                Contact c = pushOut(body, p, box, boxes, margin);
                if (c != null && (best == null || c.depth > best.depth)) best = c;
            }
            if (best != null) found.add(best);
        }
        // 2. World box sample points inside the hull.
        int[] face = new int[1];
        for (Aabb box : boxes) {
            for (Vector3 q : samplePoints(box)) {
                if (!body.worldBounds.inflate(margin).containsStrict(q, 0)) continue;
                if (insideOther(q, box, boxes)) continue; // internal point of a solid region
                double depth = ConvexHull.depthInside(body.worldNormals, body.worldOffsets, q, face);
                if (depth <= -margin || face[0] < 0) continue;
                Vector3 n = body.worldNormals[face[0]].negate();
                found.add(new Contact(body, null, q, n, depth));
            }
        }
        reduce(found, maxContacts, out);
    }

    /** Least-penetration exit through a face of {@code box} whose exit point is not inside another box. */
    private static Contact pushOut(RigidBody body, Vector3 p, Aabb box, List<Aabb> boxes, double margin) {
        double[] depths = {
                p.x() - box.minX(), box.maxX() - p.x(),
                p.y() - box.minY(), box.maxY() - p.y(),
                p.z() - box.minZ(), box.maxZ() - p.z()};
        Vector3[] normals = {
                new Vector3(-1, 0, 0), new Vector3(1, 0, 0),
                new Vector3(0, -1, 0), new Vector3(0, 1, 0),
                new Vector3(0, 0, -1), new Vector3(0, 0, 1)};
        int best = -1, fallback = -1;
        for (int f = 0; f < 6; f++) {
            if (fallback < 0 || depths[f] < depths[fallback]) fallback = f;
            if (depths[f] <= -margin) return null; // outside the margin on this axis
            Vector3 exit = p.addScaled(normals[f], Math.max(depths[f], 0) + PUSH_EPS);
            boolean blocked = false;
            for (Aabb other : boxes) {
                if (other != box && other.containsStrict(exit, 0)) { blocked = true; break; }
            }
            if (blocked) continue;
            if (best < 0 || depths[f] < depths[best]) best = f;
        }
        int f = best >= 0 ? best : fallback;
        return new Contact(body, null, p, normals[f], depths[f]);
    }

    private static boolean insideOther(Vector3 q, Aabb self, List<Aabb> boxes) {
        for (Aabb o : boxes) if (o != self && o.containsStrict(q, -1e-6)) return true;
        return false;
    }

    private static Vector3[] samplePoints(Aabb b) {
        double[] xs = {b.minX(), (b.minX() + b.maxX()) / 2, b.maxX()};
        double[] ys = {b.minY(), (b.minY() + b.maxY()) / 2, b.maxY()};
        double[] zs = {b.minZ(), (b.minZ() + b.maxZ()) / 2, b.maxZ()};
        List<Vector3> pts = new ArrayList<>(20);
        for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++) for (int k = 0; k < 3; k++) {
            int mids = (i == 1 ? 1 : 0) + (j == 1 ? 1 : 0) + (k == 1 ? 1 : 0);
            if (mids <= 1) pts.add(new Vector3(xs[i], ys[j], zs[k])); // corners + edge midpoints
        }
        return pts.toArray(new Vector3[0]);
    }

    static void bodyVsBody(RigidBody a, RigidBody b, double margin, int maxContacts, List<Contact> out) {
        // SAT over face normals of both hulls; find axis of minimum overlap.
        double bestOverlap = Double.POSITIVE_INFINITY;
        Vector3 bestAxis = null;
        for (int pass = 0; pass < 2; pass++) {
            Vector3[] normals = pass == 0 ? a.worldNormals : b.worldNormals;
            for (Vector3 axis : normals) {
                double minA = Double.POSITIVE_INFINITY, maxA = Double.NEGATIVE_INFINITY;
                double minB = Double.POSITIVE_INFINITY, maxB = Double.NEGATIVE_INFINITY;
                for (Vector3 v : a.worldVertices) { double d = v.dot(axis); minA = Math.min(minA, d); maxA = Math.max(maxA, d); }
                for (Vector3 v : b.worldVertices) { double d = v.dot(axis); minB = Math.min(minB, d); maxB = Math.max(maxB, d); }
                // Overlap with A on the positive side of the axis (normal from B to A = +axis) or negative side.
                double o1 = maxB - minA; // A above B along axis
                double o2 = maxA - minB; // A below B
                if (o1 <= -margin || o2 <= -margin) return; // separated beyond margin
                if (o1 < bestOverlap) { bestOverlap = o1; bestAxis = axis; }
                if (o2 < bestOverlap) { bestOverlap = o2; bestAxis = axis.negate(); }
            }
        }
        if (bestAxis == null) return;
        Vector3 n = bestAxis; // from B towards A
        double maxB = Double.NEGATIVE_INFINITY, minA = Double.POSITIVE_INFINITY;
        for (Vector3 v : b.worldVertices) maxB = Math.max(maxB, v.dot(n));
        for (Vector3 v : a.worldVertices) minA = Math.min(minA, v.dot(n));
        List<Contact> found = new ArrayList<>();
        int[] face = new int[1];
        double tol = Math.max(margin, 1e-4);
        for (Vector3 p : a.worldVertices) {
            double inside = ConvexHull.depthInside(b.worldNormals, b.worldOffsets, p, face);
            if (inside > -tol) found.add(new Contact(a, b, p, n, Math.min(maxB - p.dot(n), bestOverlap)));
        }
        for (Vector3 q : b.worldVertices) {
            double inside = ConvexHull.depthInside(a.worldNormals, a.worldOffsets, q, face);
            if (inside > -tol) found.add(new Contact(a, b, q, n, Math.min(q.dot(n) - minA, bestOverlap)));
        }
        if (found.isEmpty()) {
            // Edge-edge crossing: one contact between the deepest points.
            Vector3 pa = null, pb = null;
            double da = Double.POSITIVE_INFINITY, db = Double.NEGATIVE_INFINITY;
            for (Vector3 v : a.worldVertices) { double d = v.dot(n); if (d < da) { da = d; pa = v; } }
            for (Vector3 v : b.worldVertices) { double d = v.dot(n); if (d > db) { db = d; pb = v; } }
            found.add(new Contact(a, b, pa.add(pb).scale(0.5), n, bestOverlap));
        }
        reduce(found, maxContacts, out);
    }

    /** Keeps at most {@code max} contacts: the deepest, then the ones spreading the manifold widest. */
    private static void reduce(List<Contact> found, int max, List<Contact> out) {
        if (found.size() <= max) {
            out.addAll(found);
            return;
        }
        List<Contact> kept = new ArrayList<>();
        Contact deepest = found.get(0);
        for (Contact c : found) if (c.depth > deepest.depth) deepest = c;
        kept.add(deepest);
        while (kept.size() < max) {
            Contact far = null;
            double farDist = -1;
            for (Contact c : found) {
                if (kept.contains(c)) continue;
                double dmin = Double.POSITIVE_INFINITY;
                for (Contact k : kept) dmin = Math.min(dmin, c.point.sub(k.point).lengthSquared());
                if (dmin > farDist) { farDist = dmin; far = c; }
            }
            if (far == null) break;
            kept.add(far);
        }
        out.addAll(kept);
    }
}
