package dev.physicssaber.core.math;

/** Immutable 3x3 matrix, row-major (mRowCol). Used for inertia tensors and rotations. */
public record Matrix3(double m00, double m01, double m02,
                      double m10, double m11, double m12,
                      double m20, double m21, double m22) {
    public static final Matrix3 IDENTITY = new Matrix3(1, 0, 0, 0, 1, 0, 0, 0, 1);
    public static final Matrix3 ZERO = new Matrix3(0, 0, 0, 0, 0, 0, 0, 0, 0);

    public static Matrix3 diagonal(double a, double b, double c) {
        return new Matrix3(a, 0, 0, 0, b, 0, 0, 0, c);
    }

    public Vector3 transform(Vector3 v) {
        return new Vector3(
                m00 * v.x() + m01 * v.y() + m02 * v.z(),
                m10 * v.x() + m11 * v.y() + m12 * v.z(),
                m20 * v.x() + m21 * v.y() + m22 * v.z());
    }

    public Matrix3 multiply(Matrix3 b) {
        return new Matrix3(
                m00 * b.m00 + m01 * b.m10 + m02 * b.m20, m00 * b.m01 + m01 * b.m11 + m02 * b.m21, m00 * b.m02 + m01 * b.m12 + m02 * b.m22,
                m10 * b.m00 + m11 * b.m10 + m12 * b.m20, m10 * b.m01 + m11 * b.m11 + m12 * b.m21, m10 * b.m02 + m11 * b.m12 + m12 * b.m22,
                m20 * b.m00 + m21 * b.m10 + m22 * b.m20, m20 * b.m01 + m21 * b.m11 + m22 * b.m21, m20 * b.m02 + m21 * b.m12 + m22 * b.m22);
    }

    public Matrix3 transpose() {
        return new Matrix3(m00, m10, m20, m01, m11, m21, m02, m12, m22);
    }

    public Matrix3 add(Matrix3 b) {
        return new Matrix3(m00 + b.m00, m01 + b.m01, m02 + b.m02, m10 + b.m10, m11 + b.m11, m12 + b.m12,
                m20 + b.m20, m21 + b.m21, m22 + b.m22);
    }

    public Matrix3 scale(double s) {
        return new Matrix3(m00 * s, m01 * s, m02 * s, m10 * s, m11 * s, m12 * s, m20 * s, m21 * s, m22 * s);
    }

    public double trace() { return m00 + m11 + m22; }

    public double determinant() {
        return m00 * (m11 * m22 - m12 * m21) - m01 * (m10 * m22 - m12 * m20) + m02 * (m10 * m21 - m11 * m20);
    }

    /** Inverse; returns ZERO for singular matrices (treated as infinite inertia by callers). */
    public Matrix3 inverse() {
        double det = determinant();
        if (Math.abs(det) < 1e-18) return ZERO;
        double inv = 1.0 / det;
        return new Matrix3(
                (m11 * m22 - m12 * m21) * inv, (m02 * m21 - m01 * m22) * inv, (m01 * m12 - m02 * m11) * inv,
                (m12 * m20 - m10 * m22) * inv, (m00 * m22 - m02 * m20) * inv, (m02 * m10 - m00 * m12) * inv,
                (m10 * m21 - m11 * m20) * inv, (m01 * m20 - m00 * m21) * inv, (m00 * m11 - m01 * m10) * inv);
    }

    /** Outer product a * b^T. */
    public static Matrix3 outer(Vector3 a, Vector3 b) {
        return new Matrix3(a.x() * b.x(), a.x() * b.y(), a.x() * b.z(),
                a.y() * b.x(), a.y() * b.y(), a.y() * b.z(),
                a.z() * b.x(), a.z() * b.y(), a.z() * b.z());
    }
}
