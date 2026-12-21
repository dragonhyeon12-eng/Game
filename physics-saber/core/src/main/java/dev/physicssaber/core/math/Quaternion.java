package dev.physicssaber.core.math;

/** Immutable unit quaternion (w + xi + yj + zk) used for rigid-body orientation. */
public record Quaternion(double w, double x, double y, double z) {
    public static final Quaternion IDENTITY = new Quaternion(1, 0, 0, 0);

    public static Quaternion fromAxisAngle(Vector3 axis, double angle) {
        Vector3 n = axis.normalize();
        double s = Math.sin(angle * 0.5);
        return new Quaternion(Math.cos(angle * 0.5), n.x() * s, n.y() * s, n.z() * s);
    }

    public Quaternion multiply(Quaternion q) {
        return new Quaternion(
                w * q.w - x * q.x - y * q.y - z * q.z,
                w * q.x + x * q.w + y * q.z - z * q.y,
                w * q.y - x * q.z + y * q.w + z * q.x,
                w * q.z + x * q.y - y * q.x + z * q.w);
    }

    public Quaternion conjugate() { return new Quaternion(w, -x, -y, -z); }

    public Quaternion normalize() {
        double len = Math.sqrt(w * w + x * x + y * y + z * z);
        if (len < 1e-300) return IDENTITY;
        return new Quaternion(w / len, x / len, y / len, z / len);
    }

    /** Rotates v by this quaternion. */
    public Vector3 rotate(Vector3 v) {
        // v' = v + 2 * r x (r x v + w v), r = (x,y,z)
        double tx = 2 * (y * v.z() - z * v.y());
        double ty = 2 * (z * v.x() - x * v.z());
        double tz = 2 * (x * v.y() - y * v.x());
        return new Vector3(
                v.x() + w * tx + (y * tz - z * ty),
                v.y() + w * ty + (z * tx - x * tz),
                v.z() + w * tz + (x * ty - y * tx));
    }

    public Vector3 inverseRotate(Vector3 v) { return conjugate().rotate(v); }

    /** First-order integration of angular velocity omega (world space) over dt. */
    public Quaternion integrate(Vector3 omega, double dt) {
        Quaternion spin = new Quaternion(0, omega.x(), omega.y(), omega.z()).multiply(this);
        double h = 0.5 * dt;
        return new Quaternion(w + spin.w * h, x + spin.x * h, y + spin.y * h, z + spin.z * h).normalize();
    }

    public Matrix3 toMatrix() {
        double xx = x * x, yy = y * y, zz = z * z;
        double xy = x * y, xz = x * z, yz = y * z, wx = w * x, wy = w * y, wz = w * z;
        return new Matrix3(
                1 - 2 * (yy + zz), 2 * (xy - wz), 2 * (xz + wy),
                2 * (xy + wz), 1 - 2 * (xx + zz), 2 * (yz - wx),
                2 * (xz - wy), 2 * (yz + wx), 1 - 2 * (xx + yy));
    }

    public double dot(Quaternion q) { return w * q.w + x * q.x + y * q.y + z * q.z; }

    /** Spherical linear interpolation along the shortest arc. */
    public Quaternion slerp(Quaternion to, double t) {
        double cos = dot(to);
        Quaternion end = to;
        if (cos < 0) {
            cos = -cos;
            end = new Quaternion(-to.w, -to.x, -to.y, -to.z);
        }
        double a, b;
        if (cos > 0.9995) {
            a = 1 - t;
            b = t;
        } else {
            double theta = Math.acos(cos);
            double sin = Math.sin(theta);
            a = Math.sin((1 - t) * theta) / sin;
            b = Math.sin(t * theta) / sin;
        }
        return new Quaternion(a * w + b * end.w, a * x + b * end.x, a * y + b * end.y, a * z + b * end.z).normalize();
    }
}
