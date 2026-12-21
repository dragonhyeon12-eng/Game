package dev.physicssaber.core.physics;

import dev.physicssaber.core.math.Vector3;

/** Tunables for {@link PhysicsWorld}. Units: blocks (= metres), seconds, kilograms. */
public final class PhysicsSettings {
    public Vector3 gravity = new Vector3(0, -9.81, 0);
    /** Physics sub-steps per {@link PhysicsWorld#step} call (one Minecraft tick = 1/20 s). */
    public int substeps = 4;
    /** Velocity solver iterations per sub-step. */
    public int velocityIterations = 10;
    /** Split-impulse position iterations per sub-step. */
    public int positionIterations = 4;
    /** Allowed penetration before positional correction kicks in. */
    public double linearSlop = 0.005;
    /** Fraction of excess penetration removed per sub-step (split impulse, adds no energy). */
    public double baumgarte = 0.25;
    /** Base speculative contact margin; grows with speed to prevent tunnelling. */
    public double contactMargin = 0.02;
    /** Approach speed below which collisions are perfectly inelastic (prevents resting jitter). */
    public double restitutionThreshold = 1.0;
    public double linearDamping = 0.05;
    public double angularDamping = 0.15;
    public double maxLinearSpeed = 60;
    public double maxAngularSpeed = 40;
    public double sleepLinearSpeed = 0.06;
    public double sleepAngularSpeed = 0.12;
    public double timeToSleep = 0.6;
    /** Maximum contacts kept per body pair. */
    public int maxContactsPerPair = 8;
}
