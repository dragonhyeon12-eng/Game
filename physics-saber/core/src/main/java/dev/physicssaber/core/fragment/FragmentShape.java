package dev.physicssaber.core.fragment;

import dev.physicssaber.core.collision.ConvexHull;
import dev.physicssaber.core.geometry.MassProperties;
import dev.physicssaber.core.geometry.TriMesh;
import dev.physicssaber.core.math.Matrix3;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.core.physics.RigidBody;

import java.util.ArrayList;
import java.util.List;

/**
 * Immutable shape of one fragment: render/geometry mesh in centre-of-mass local space plus derived
 * physical properties. {@code localMesh} is what gets cut and rendered; {@code hull} is what collides.
 */
public record FragmentShape(TriMesh localMesh, ConvexHull hull, double volume, Matrix3 unitInertia) {
    /**
     * Builds a shape from a mesh given in some frame; returns the shape and, via
     * {@code centroidOut[0]}, the centre of mass in that frame.
     */
    public static FragmentShape fromMesh(TriMesh mesh, Vector3[] centroidOut) {
        MassProperties mp = MassProperties.of(mesh);
        TriMesh local = mesh.translated(mp.centroid().negate());
        List<Vector3> pts = new ArrayList<>(local.vertexCount());
        for (int i = 0; i < local.vertexCount(); i++) pts.add(local.vertex(i));
        ConvexHull hull = ConvexHull.build(pts, ConvexHull.DEFAULT_MAX_VERTICES);
        if (centroidOut != null) centroidOut[0] = mp.centroid();
        Matrix3 inertia = mp.volume() > 0 ? mp.inertiaAboutCentroid().scale(1.0 / mp.volume()) : Matrix3.IDENTITY.scale(1e-3);
        return new FragmentShape(local, hull, Math.max(mp.volume(), 0), inertia);
    }

    /** Creates a rigid body for this shape with the given density (kg per cubic block). */
    public RigidBody createBody(double density, Vector3 position, Quaternion orientation) {
        double mass = Math.max(volume * density, 1e-3);
        return new RigidBody(hull, mass, unitInertia.scale(mass), position, orientation);
    }
}
