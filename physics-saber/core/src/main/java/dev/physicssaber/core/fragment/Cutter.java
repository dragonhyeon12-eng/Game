package dev.physicssaber.core.fragment;

import dev.physicssaber.core.geometry.ConnectedComponents;
import dev.physicssaber.core.geometry.MeshSlicer;
import dev.physicssaber.core.geometry.Plane;
import dev.physicssaber.core.geometry.TriMesh;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;

import java.util.ArrayList;
import java.util.List;

/**
 * Cuts a live fragment by a world-space plane and produces one {@link Piece} per connected
 * component, each with its own world transform and the velocity it inherits from the parent
 * (v + w x r, so spinning parents fling their pieces correctly).
 */
public final class Cutter {
    private Cutter() {}

    /** One resulting piece; {@code side} is +1 for the plane's positive half-space, -1 for the negative one. */
    public record Piece(FragmentShape shape, Vector3 position, Quaternion orientation, Vector3 velocity,
                        Vector3 angularVelocity, int side) {}

    /**
     * @param minVolume pieces below this volume are discarded (no simulation of tiny debris)
     * @return the pieces, or an empty list if the plane does not intersect the fragment
     */
    public static List<Piece> cut(FragmentShape shape, Vector3 position, Quaternion orientation, Vector3 velocity,
                                  Vector3 angularVelocity, Plane worldPlane, int capSurface, double minVolume) {
        Plane local = worldPlane.toLocal(position, orientation);
        MeshSlicer.Result r = MeshSlicer.slice(shape.localMesh(), local, capSurface);
        if (!r.intersected()) return List.of();
        List<Piece> out = new ArrayList<>();
        addPieces(out, r.positive(), +1, position, orientation, velocity, angularVelocity, minVolume);
        addPieces(out, r.negative(), -1, position, orientation, velocity, angularVelocity, minVolume);
        return out;
    }

    private static void addPieces(List<Piece> out, TriMesh half, int side, Vector3 position, Quaternion orientation,
                                  Vector3 velocity, Vector3 angularVelocity, double minVolume) {
        for (TriMesh component : ConnectedComponents.split(half)) {
            Vector3[] centroid = new Vector3[1];
            FragmentShape s = FragmentShape.fromMesh(component, centroid);
            if (s.volume() < minVolume) continue;
            Vector3 worldCentroid = orientation.rotate(centroid[0]).add(position);
            Vector3 v = velocity.add(angularVelocity.cross(worldCentroid.sub(position)));
            out.add(new Piece(s, worldCentroid, orientation, v, angularVelocity, side));
        }
    }
}
