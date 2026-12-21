package dev.physicssaber.core.physics;

import dev.physicssaber.core.math.Vector3;

/**
 * One contact point. {@code normal} points from B towards A: A is pushed along +normal, B along
 * -normal. {@code b == null} means static world geometry. Negative depth = speculative (gap).
 */
final class Contact {
    final RigidBody a, b;
    final Vector3 point, normal;
    final double depth;

    // Solver data.
    Vector3 rA, rB, t1, t2;
    double normalMass, tangentMass1, tangentMass2;
    double velocityBias, friction;
    double normalImpulse, tangentImpulse1, tangentImpulse2, pseudoImpulse;

    Contact(RigidBody a, RigidBody b, Vector3 point, Vector3 normal, double depth) {
        this.a = a;
        this.b = b;
        this.point = point;
        this.normal = normal;
        this.depth = depth;
    }
}
