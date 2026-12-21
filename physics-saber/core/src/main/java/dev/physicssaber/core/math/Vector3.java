package dev.physicssaber.core.math;

/**
 * Immutable double-precision 3D vector. Minecraft-independent so that the geometry and physics
 * layers can be unit-tested without a game environment.
 */
public record Vector3(double x, double y, double z) {
    public static final Vector3 ZERO = new Vector3(0, 0, 0);
    public static final Vector3 UNIT_X = new Vector3(1, 0, 0);
    public static final Vector3 UNIT_Y = new Vector3(0, 1, 0);
    public static final Vector3 UNIT_Z = new Vector3(0, 0, 1);

    public Vector3 add(Vector3 o) { return new Vector3(x + o.x, y + o.y, z + o.z); }
    public Vector3 add(double ax, double ay, double az) { return new Vector3(x + ax, y + ay, z + az); }
    public Vector3 sub(Vector3 o) { return new Vector3(x - o.x, y - o.y, z - o.z); }
    public Vector3 scale(double s) { return new Vector3(x * s, y * s, z * s); }
    public Vector3 negate() { return new Vector3(-x, -y, -z); }
    /** this + o * s */
    public Vector3 addScaled(Vector3 o, double s) { return new Vector3(x + o.x * s, y + o.y * s, z + o.z * s); }
    public double dot(Vector3 o) { return x * o.x + y * o.y + z * o.z; }
    public Vector3 cross(Vector3 o) {
        return new Vector3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
    }
    public double lengthSquared() { return x * x + y * y + z * z; }
    public double length() { return Math.sqrt(lengthSquared()); }
    public double distance(Vector3 o) { return sub(o).length(); }

    public Vector3 normalize() {
        double len = length();
        if (len < 1e-300) return ZERO;
        return scale(1.0 / len);
    }

    public Vector3 lerp(Vector3 o, double t) {
        return new Vector3(x + (o.x - x) * t, y + (o.y - y) * t, z + (o.z - z) * t);
    }

    public Vector3 min(Vector3 o) { return new Vector3(Math.min(x, o.x), Math.min(y, o.y), Math.min(z, o.z)); }
    public Vector3 max(Vector3 o) { return new Vector3(Math.max(x, o.x), Math.max(y, o.y), Math.max(z, o.z)); }

    public double get(int axis) {
        return switch (axis) {
            case 0 -> x;
            case 1 -> y;
            default -> z;
        };
    }

    public boolean isFinite() { return Double.isFinite(x) && Double.isFinite(y) && Double.isFinite(z); }

    /** Any unit vector perpendicular to this (assumed non-zero) vector. */
    public Vector3 anyPerpendicular() {
        Vector3 axis = Math.abs(x) < 0.57 ? UNIT_X : (Math.abs(y) < 0.57 ? UNIT_Y : UNIT_Z);
        return cross(axis).normalize();
    }
}
