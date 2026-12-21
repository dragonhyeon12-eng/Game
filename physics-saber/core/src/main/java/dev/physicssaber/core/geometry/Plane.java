package dev.physicssaber.core.geometry;

import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;

/** Oriented plane {p : normal . p = offset}. The "positive" half-space is normal . p > offset. */
public record Plane(Vector3 normal, double offset) {
    public Plane {
        double len = normal.length();
        if (!(len > 1e-12)) throw new IllegalArgumentException("Plane normal must be non-zero");
        normal = normal.scale(1.0 / len);
        offset = offset / len;
    }

    public static Plane throughPoint(Vector3 normal, Vector3 point) {
        Vector3 n = normal.normalize();
        return new Plane(n, n.dot(point));
    }

    public double signedDistance(Vector3 p) { return normal.dot(p) - offset; }

    public double signedDistance(double x, double y, double z) {
        return normal.x() * x + normal.y() * y + normal.z() * z - offset;
    }

    public Plane flip() { return new Plane(normal.negate(), -offset); }

    /**
     * Expresses this world-space plane in a body's local frame, where world = rotation * local + position.
     */
    public Plane toLocal(Vector3 position, Quaternion rotation) {
        Vector3 localNormal = rotation.inverseRotate(normal);
        return new Plane(localNormal, offset - normal.dot(position));
    }
}
