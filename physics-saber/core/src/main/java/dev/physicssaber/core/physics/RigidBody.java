package dev.physicssaber.core.physics;

import dev.physicssaber.core.collision.Aabb;
import dev.physicssaber.core.collision.ConvexHull;
import dev.physicssaber.core.math.Matrix3;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;

/**
 * A rigid body: dynamic, or static (immovable, see {@link #makeStatic}). Local frame origin is the centre of mass; {@code position} is the world
 * position of the centre of mass and {@code orientation} rotates local to world.
 */
public final class RigidBody {
    private static int nextId = 1;

    public final int id;
    public final ConvexHull hull;
    public final double mass, invMass;
    public final Matrix3 inertiaLocal, invInertiaLocal;
    public double friction = 0.6;
    public double restitution = 0.2;

    public Vector3 position;
    public Quaternion orientation;
    public Vector3 velocity = Vector3.ZERO;
    public Vector3 angularVelocity = Vector3.ZERO;

    boolean sleeping;
    double sleepTimer;
    private boolean isStatic;
    /** Opaque link back to the owner (e.g. the Minecraft entity). */
    public Object userData;

    // Per-substep derived state.
    Matrix3 invInertiaWorld = Matrix3.ZERO;
    final Vector3[] worldVertices;
    final Vector3[] worldNormals;
    final double[] worldOffsets;
    Aabb worldBounds;
    // Split-impulse pseudo velocities (position correction only).
    Vector3 pseudoVelocity = Vector3.ZERO;
    Vector3 pseudoAngularVelocity = Vector3.ZERO;

    public RigidBody(ConvexHull hull, double mass, Matrix3 inertiaLocal, Vector3 position, Quaternion orientation) {
        synchronized (RigidBody.class) {
            this.id = nextId++;
        }
        this.hull = hull;
        this.mass = mass;
        this.invMass = mass > 0 ? 1.0 / mass : 0;
        this.inertiaLocal = inertiaLocal;
        this.invInertiaLocal = inertiaLocal.inverse();
        this.position = position;
        this.orientation = orientation.normalize();
        this.worldVertices = new Vector3[hull.vertices().length];
        this.worldNormals = new Vector3[hull.normals().length];
        this.worldOffsets = new double[hull.normals().length];
        updateDerived();
    }

    public boolean isSleeping() { return sleeping; }

    /** Static bodies never move: other bodies collide with them as with an infinitely heavy body. */
    public boolean isStatic() { return isStatic; }

    /**
     * Makes the body immovable for good. It is kept permanently asleep, which the solver already treats
     * as infinite mass and the integrator skips; waking and impulses are ignored.
     */
    public void makeStatic() {
        isStatic = true;
        putToSleep();
    }

    public void wake() {
        if (isStatic) return;
        sleeping = false;
        sleepTimer = 0;
    }

    public void putToSleep() {
        sleeping = true;
        velocity = Vector3.ZERO;
        angularVelocity = Vector3.ZERO;
    }

    public Aabb worldBounds() { return worldBounds; }

    public Vector3 localToWorld(Vector3 local) { return orientation.rotate(local).add(position); }

    public Vector3 worldToLocal(Vector3 world) { return orientation.inverseRotate(world.sub(position)); }

    /** Velocity of a world-space point attached to the body. */
    public Vector3 pointVelocity(Vector3 worldPoint) {
        return velocity.add(angularVelocity.cross(worldPoint.sub(position)));
    }

    public void applyImpulse(Vector3 impulse, Vector3 worldPoint) {
        if (isStatic) return;
        velocity = velocity.addScaled(impulse, invMass);
        angularVelocity = angularVelocity.add(invInertiaWorld.transform(worldPoint.sub(position).cross(impulse)));
        wake();
    }

    public double kineticEnergy() {
        Matrix3 r = orientation.toMatrix();
        Matrix3 iWorld = r.multiply(inertiaLocal).multiply(r.transpose());
        return 0.5 * mass * velocity.lengthSquared() + 0.5 * angularVelocity.dot(iWorld.transform(angularVelocity));
    }

    void updateDerived() {
        Matrix3 r = orientation.toMatrix();
        invInertiaWorld = r.multiply(invInertiaLocal).multiply(r.transpose());
        double minX = Double.POSITIVE_INFINITY, minY = minX, minZ = minX;
        double maxX = Double.NEGATIVE_INFINITY, maxY = maxX, maxZ = maxX;
        Vector3[] lv = hull.vertices();
        for (int i = 0; i < lv.length; i++) {
            Vector3 w = r.transform(lv[i]).add(position);
            worldVertices[i] = w;
            minX = Math.min(minX, w.x()); maxX = Math.max(maxX, w.x());
            minY = Math.min(minY, w.y()); maxY = Math.max(maxY, w.y());
            minZ = Math.min(minZ, w.z()); maxZ = Math.max(maxZ, w.z());
        }
        Vector3[] ln = hull.normals();
        double[] lo = hull.offsets();
        for (int f = 0; f < ln.length; f++) {
            Vector3 n = r.transform(ln[f]);
            worldNormals[f] = n;
            worldOffsets[f] = lo[f] + n.dot(position);
        }
        worldBounds = new Aabb(minX, minY, minZ, maxX, maxY, maxZ);
    }
}
