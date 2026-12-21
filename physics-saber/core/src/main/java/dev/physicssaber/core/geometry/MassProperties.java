package dev.physicssaber.core.geometry;

import dev.physicssaber.core.math.Matrix3;
import dev.physicssaber.core.math.Vector3;

/**
 * Exact volume, centre of mass and inertia tensor of a closed triangle mesh with uniform density,
 * computed by summing signed tetrahedra (origin, a, b, c) using the canonical tetrahedron
 * covariance (Blow &amp; Binstock, "How to find the inertia tensor (or other mass properties) of a 3D solid body").
 */
public record MassProperties(double volume, Vector3 centroid, Matrix3 inertiaAboutCentroid) {
    private static final Matrix3 CANONICAL = new Matrix3(
            1 / 60.0, 1 / 120.0, 1 / 120.0,
            1 / 120.0, 1 / 60.0, 1 / 120.0,
            1 / 120.0, 1 / 120.0, 1 / 60.0);

    /** Mass properties for density 1 (mass == volume). */
    public static MassProperties of(TriMesh mesh) {
        double volume = 0;
        double cx = 0, cy = 0, cz = 0;
        Matrix3 covariance = Matrix3.ZERO;
        // Use a reference point inside the bounds to reduce cancellation error for far-from-origin meshes.
        Vector3[] bounds = mesh.boundsMinMax();
        Vector3 ref = bounds[0].add(bounds[1]).scale(0.5);
        for (int t = 0; t < mesh.triangleCount(); t++) {
            Vector3 a = mesh.corner(t, 0).sub(ref), b = mesh.corner(t, 1).sub(ref), c = mesh.corner(t, 2).sub(ref);
            Matrix3 A = new Matrix3(a.x(), b.x(), c.x(), a.y(), b.y(), c.y(), a.z(), b.z(), c.z());
            double det = A.determinant(); // 6 * signed tetra volume
            volume += det / 6.0;
            cx += det / 6.0 * (a.x() + b.x() + c.x()) / 4.0;
            cy += det / 6.0 * (a.y() + b.y() + c.y()) / 4.0;
            cz += det / 6.0 * (a.z() + b.z() + c.z()) / 4.0;
            covariance = covariance.add(A.multiply(CANONICAL).multiply(A.transpose()).scale(det));
        }
        if (Math.abs(volume) < 1e-15) return new MassProperties(0, ref, Matrix3.ZERO);
        Vector3 comRel = new Vector3(cx / volume, cy / volume, cz / volume);
        // Shift covariance from the reference point to the centre of mass: C' = C - m * c c^T.
        Matrix3 cov = covariance.add(Matrix3.outer(comRel, comRel).scale(-volume));
        Matrix3 inertia = Matrix3.IDENTITY.scale(cov.trace()).add(cov.scale(-1));
        return new MassProperties(volume, comRel.add(ref), inertia);
    }
}
