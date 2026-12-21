package dev.physicssaber.core.collision;

import dev.physicssaber.core.math.Vector3;

/** Axis-aligned bounding box. */
public record Aabb(double minX, double minY, double minZ, double maxX, double maxY, double maxZ) {
    public static Aabb of(Vector3 min, Vector3 max) {
        return new Aabb(min.x(), min.y(), min.z(), max.x(), max.y(), max.z());
    }

    public Aabb inflate(double d) {
        return new Aabb(minX - d, minY - d, minZ - d, maxX + d, maxY + d, maxZ + d);
    }

    public boolean intersects(Aabb o) {
        return minX < o.maxX && maxX > o.minX && minY < o.maxY && maxY > o.minY && minZ < o.maxZ && maxZ > o.minZ;
    }

    /** Strict interior test, shrunk by {@code inset} on every side. */
    public boolean containsStrict(Vector3 p, double inset) {
        return p.x() > minX + inset && p.x() < maxX - inset && p.y() > minY + inset && p.y() < maxY - inset
                && p.z() > minZ + inset && p.z() < maxZ - inset;
    }

    public Vector3 min() { return new Vector3(minX, minY, minZ); }
    public Vector3 max() { return new Vector3(maxX, maxY, maxZ); }
    public Vector3 center() { return new Vector3((minX + maxX) / 2, (minY + maxY) / 2, (minZ + maxZ) / 2); }
}
