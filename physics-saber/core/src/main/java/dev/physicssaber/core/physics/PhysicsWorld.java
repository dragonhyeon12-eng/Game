package dev.physicssaber.core.physics;

import dev.physicssaber.core.collision.Aabb;
import dev.physicssaber.core.collision.StaticWorld;
import dev.physicssaber.core.math.Matrix3;
import dev.physicssaber.core.math.Vector3;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * Rigid-body simulation: semi-implicit Euler integration with a sequential-impulse contact solver
 * (Coulomb friction with two tangent directions, restitution with a velocity threshold),
 * speculative contacts against tunnelling and split-impulse position correction.
 * <p>
 * The world is deliberately independent of Minecraft: the game adapter provides a
 * {@link StaticWorld} and calls {@link #step(double)} once per server tick. Not thread-safe; use
 * from the server thread only.
 */
public final class PhysicsWorld {
    private final List<RigidBody> bodies = new ArrayList<>();
    private final PhysicsSettings settings;
    private StaticWorld staticWorld;
    private final List<Contact> contacts = new ArrayList<>();
    private final List<Aabb> boxScratch = new ArrayList<>();
    private long stepCount;

    public PhysicsWorld(PhysicsSettings settings, StaticWorld staticWorld) {
        this.settings = settings;
        this.staticWorld = staticWorld;
    }

    public PhysicsSettings settings() { return settings; }
    public void setStaticWorld(StaticWorld world) { this.staticWorld = world; }
    public List<RigidBody> bodies() { return Collections.unmodifiableList(bodies); }

    public void addBody(RigidBody body) {
        body.updateDerived();
        bodies.add(body);
    }

    public void removeBody(RigidBody body) { bodies.remove(body); }

    /** Advances the simulation by {@code dt} seconds using the configured number of sub-steps. */
    public void step(double dt) {
        int n = Math.max(1, settings.substeps);
        double h = dt / n;
        for (int i = 0; i < n; i++) substep(h);
        stepCount++;
        if (stepCount % 10 == 0) revalidateSleepers();
    }

    private void substep(double h) {
        PhysicsSettings s = settings;
        // 1. External forces.
        double linDamp = 1.0 / (1.0 + h * s.linearDamping);
        double angDamp = 1.0 / (1.0 + h * s.angularDamping);
        for (RigidBody b : bodies) {
            if (b.sleeping) continue;
            b.velocity = b.velocity.addScaled(s.gravity, h).scale(linDamp);
            b.angularVelocity = b.angularVelocity.scale(angDamp);
            b.updateDerived();
        }
        // 2. Collision detection.
        contacts.clear();
        for (int i = 0; i < bodies.size(); i++) {
            RigidBody b = bodies.get(i);
            if (b.sleeping) continue;
            double margin = margin(b, h);
            boxScratch.clear();
            staticWorld.collectBoxes(b.worldBounds.inflate(margin), boxScratch);
            ContactGenerator.bodyVsWorld(b, boxScratch, margin, s.maxContactsPerPair, contacts);
        }
        for (int i = 0; i < bodies.size(); i++) {
            RigidBody a = bodies.get(i);
            for (int j = i + 1; j < bodies.size(); j++) {
                RigidBody b = bodies.get(j);
                if (a.sleeping && b.sleeping) continue;
                double margin = Math.max(margin(a, h), margin(b, h));
                if (!a.worldBounds.inflate(margin).intersects(b.worldBounds)) continue;
                int before = contacts.size();
                ContactGenerator.bodyVsBody(a, b, margin, s.maxContactsPerPair, contacts);
                if (contacts.size() > before) wakeOnContact(a, b, h);
            }
        }
        // 3. Velocity solve.
        for (Contact c : contacts) prepare(c, h);
        for (int it = 0; it < s.velocityIterations; it++) {
            for (Contact c : contacts) solveVelocity(c);
        }
        // 4. Position correction via split impulses (pseudo velocities, discarded after integration).
        for (int it = 0; it < s.positionIterations; it++) {
            for (Contact c : contacts) solvePosition(c, h);
        }
        // 5. Integrate.
        for (RigidBody b : bodies) {
            if (b.sleeping) continue;
            clampVelocities(b);
            b.position = b.position.addScaled(b.velocity.add(b.pseudoVelocity), h);
            b.orientation = b.orientation.integrate(b.angularVelocity.add(b.pseudoAngularVelocity), h);
            b.pseudoVelocity = Vector3.ZERO;
            b.pseudoAngularVelocity = Vector3.ZERO;
            b.updateDerived();
            updateSleep(b, h);
        }
    }

    private double margin(RigidBody b, double h) {
        return Math.max(settings.contactMargin, (b.velocity.length() + b.angularVelocity.length() * b.hull.radius()) * h * 1.5);
    }

    private static boolean dynamic(RigidBody b) { return b != null && !b.sleeping; }

    private static Vector3 velocityAt(RigidBody b, Vector3 r) {
        return b.velocity.add(b.angularVelocity.cross(r));
    }

    private static double effectiveMass(Contact c, Vector3 dir) {
        double k = 0;
        if (dynamic(c.a)) {
            Vector3 rn = c.rA.cross(dir);
            k += c.a.invMass + rn.dot(c.a.invInertiaWorld.transform(rn));
        }
        if (dynamic(c.b)) {
            Vector3 rn = c.rB.cross(dir);
            k += c.b.invMass + rn.dot(c.b.invInertiaWorld.transform(rn));
        }
        return k > 0 ? 1.0 / k : 0;
    }

    private Vector3 relativeVelocity(Contact c) {
        Vector3 v = dynamic(c.a) ? velocityAt(c.a, c.rA) : Vector3.ZERO;
        if (dynamic(c.b)) v = v.sub(velocityAt(c.b, c.rB));
        return v;
    }

    private void prepare(Contact c, double h) {
        c.rA = c.point.sub(c.a.position);
        c.rB = c.b != null ? c.point.sub(c.b.position) : Vector3.ZERO;
        c.t1 = c.normal.anyPerpendicular();
        c.t2 = c.normal.cross(c.t1);
        c.normalMass = effectiveMass(c, c.normal);
        c.tangentMass1 = effectiveMass(c, c.t1);
        c.tangentMass2 = effectiveMass(c, c.t2);
        c.friction = Math.sqrt(c.a.friction * (c.b != null ? c.b.friction : 0.7));
        double restitution = Math.max(c.a.restitution, c.b != null ? c.b.restitution : 0.0);
        double vn = relativeVelocity(c).dot(c.normal);
        if (c.depth < 0) {
            // Speculative: allow closing the gap this sub-step but not more. Bounce if it closes now.
            boolean closesNow = -vn * h >= -c.depth;
            c.velocityBias = c.depth / h;
            if (closesNow && vn < -settings.restitutionThreshold) c.velocityBias = -restitution * vn;
        } else {
            c.velocityBias = vn < -settings.restitutionThreshold ? -restitution * vn : 0;
        }
    }

    private void applyImpulse(Contact c, Vector3 impulse) {
        if (dynamic(c.a)) {
            c.a.velocity = c.a.velocity.addScaled(impulse, c.a.invMass);
            c.a.angularVelocity = c.a.angularVelocity.add(c.a.invInertiaWorld.transform(c.rA.cross(impulse)));
        }
        if (dynamic(c.b)) {
            c.b.velocity = c.b.velocity.addScaled(impulse, -c.b.invMass);
            c.b.angularVelocity = c.b.angularVelocity.sub(c.b.invInertiaWorld.transform(c.rB.cross(impulse)));
        }
    }

    private void solveVelocity(Contact c) {
        if (c.normalMass == 0) return;
        Vector3 vrel = relativeVelocity(c);
        // Friction first (uses last iteration's normal impulse as the bound).
        double maxF = c.friction * c.normalImpulse;
        double jt1 = -vrel.dot(c.t1) * c.tangentMass1;
        double old1 = c.tangentImpulse1;
        c.tangentImpulse1 = clamp(old1 + jt1, -maxF, maxF);
        double jt2 = -vrel.dot(c.t2) * c.tangentMass2;
        double old2 = c.tangentImpulse2;
        c.tangentImpulse2 = clamp(old2 + jt2, -maxF, maxF);
        applyImpulse(c, c.t1.scale(c.tangentImpulse1 - old1).add(c.t2.scale(c.tangentImpulse2 - old2)));
        // Normal.
        double vn = relativeVelocity(c).dot(c.normal);
        double jn = (c.velocityBias - vn) * c.normalMass;
        double oldN = c.normalImpulse;
        c.normalImpulse = Math.max(0, oldN + jn);
        applyImpulse(c, c.normal.scale(c.normalImpulse - oldN));
    }

    private void solvePosition(Contact c, double h) {
        if (c.normalMass == 0 || c.depth <= settings.linearSlop) return;
        double bias = settings.baumgarte * (c.depth - settings.linearSlop) / h;
        Vector3 pv = dynamic(c.a) ? c.a.pseudoVelocity.add(c.a.pseudoAngularVelocity.cross(c.rA)) : Vector3.ZERO;
        if (dynamic(c.b)) pv = pv.sub(c.b.pseudoVelocity.add(c.b.pseudoAngularVelocity.cross(c.rB)));
        double jn = (bias - pv.dot(c.normal)) * c.normalMass;
        double old = c.pseudoImpulse;
        c.pseudoImpulse = Math.max(0, old + jn);
        Vector3 impulse = c.normal.scale(c.pseudoImpulse - old);
        if (dynamic(c.a)) {
            c.a.pseudoVelocity = c.a.pseudoVelocity.addScaled(impulse, c.a.invMass);
            c.a.pseudoAngularVelocity = c.a.pseudoAngularVelocity.add(c.a.invInertiaWorld.transform(c.rA.cross(impulse)));
        }
        if (dynamic(c.b)) {
            c.b.pseudoVelocity = c.b.pseudoVelocity.addScaled(impulse, -c.b.invMass);
            c.b.pseudoAngularVelocity = c.b.pseudoAngularVelocity.sub(c.b.invInertiaWorld.transform(c.rB.cross(impulse)));
        }
    }

    private void clampVelocities(RigidBody b) {
        double v = b.velocity.length();
        if (v > settings.maxLinearSpeed) b.velocity = b.velocity.scale(settings.maxLinearSpeed / v);
        double w = b.angularVelocity.length();
        if (w > settings.maxAngularSpeed) b.angularVelocity = b.angularVelocity.scale(settings.maxAngularSpeed / w);
        if (!b.velocity.isFinite() || !b.angularVelocity.isFinite()) {
            b.velocity = Vector3.ZERO;
            b.angularVelocity = Vector3.ZERO;
        }
    }

    private void updateSleep(RigidBody b, double h) {
        if (b.velocity.length() < settings.sleepLinearSpeed && b.angularVelocity.length() < settings.sleepAngularSpeed) {
            b.sleepTimer += h;
            if (b.sleepTimer >= settings.timeToSleep) b.putToSleep();
        } else {
            b.sleepTimer = 0;
        }
    }

    private void wakeOnContact(RigidBody a, RigidBody b, double h) {
        if (a.sleeping != b.sleeping) {
            RigidBody awake = a.sleeping ? b : a;
            RigidBody asleep = a.sleeping ? a : b;
            // Judge motion before this sub-step's gravity was added; otherwise every resting
            // neighbour looks like it moves at g*h and keeps waking the sleeper.
            Vector3 v = awake.velocity.addScaled(settings.gravity, -h);
            if (v.length() > settings.sleepLinearSpeed * 2 || awake.angularVelocity.length() > settings.sleepAngularSpeed * 2) {
                asleep.wake();
            }
        }
    }

    /** Wakes sleeping bodies whose support disappeared (e.g. a block below was removed). */
    private void revalidateSleepers() {
        List<Contact> scratch = new ArrayList<>();
        for (RigidBody b : bodies) {
            if (!b.sleeping || b.isStatic()) continue;
            scratch.clear();
            boxScratch.clear();
            staticWorld.collectBoxes(b.worldBounds.inflate(settings.contactMargin), boxScratch);
            ContactGenerator.bodyVsWorld(b, boxScratch, settings.contactMargin, settings.maxContactsPerPair, scratch);
            boolean supported = !scratch.isEmpty();
            if (!supported) {
                for (RigidBody o : bodies) {
                    if (o == b || !o.worldBounds.inflate(settings.contactMargin).intersects(b.worldBounds)) continue;
                    scratch.clear();
                    ContactGenerator.bodyVsBody(b, o, settings.contactMargin, settings.maxContactsPerPair, scratch);
                    if (!scratch.isEmpty()) { supported = true; break; }
                }
            }
            if (!supported) b.wake();
        }
    }

    /**
     * Whether {@code probe} (a body that need not be in this world) touches static geometry or one of
     * the bodies accepted by {@code others}, within {@code margin}. Used to decide whether a piece cut
     * from an anchored fragment is still held in place.
     */
    public boolean touches(RigidBody probe, double margin, java.util.function.Predicate<RigidBody> others) {
        List<Contact> scratch = new ArrayList<>();
        List<Aabb> boxes = new ArrayList<>();
        staticWorld.collectBoxes(probe.worldBounds.inflate(margin), boxes);
        ContactGenerator.bodyVsWorld(probe, boxes, margin, settings.maxContactsPerPair, scratch);
        if (!scratch.isEmpty()) return true;
        for (RigidBody o : bodies) {
            if (o == probe || !others.test(o) || !o.worldBounds.inflate(margin).intersects(probe.worldBounds)) continue;
            ContactGenerator.bodyVsBody(probe, o, margin, settings.maxContactsPerPair, scratch);
            if (!scratch.isEmpty()) return true;
        }
        return false;
    }

    /** Wakes every body touching {@code region} (call after the world changes there). */
    public void wakeBodiesIn(Aabb region) {
        for (RigidBody b : bodies) if (b.sleeping && b.worldBounds.intersects(region)) b.wake();
    }

    private static double clamp(double v, double lo, double hi) { return Math.max(lo, Math.min(hi, v)); }

    /** Exposed for diagnostics/tests. */
    public int lastContactCount() { return contacts.size(); }

}
