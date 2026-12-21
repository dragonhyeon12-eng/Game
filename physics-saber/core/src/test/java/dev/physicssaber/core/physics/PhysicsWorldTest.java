package dev.physicssaber.core.physics;

import dev.physicssaber.core.fragment.Cutter;
import dev.physicssaber.core.fragment.FragmentShape;
import dev.physicssaber.core.geometry.Plane;
import dev.physicssaber.core.geometry.SurfaceIds;
import dev.physicssaber.core.geometry.TestShapes;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class PhysicsWorldTest {
    private static final double TICK = 0.05;

    private static RigidBody cube(double size, Vector3 pos, Quaternion rot) {
        return FragmentShape.fromMesh(TestShapes.cube(size), null).createBody(2000, pos, rot);
    }

    private static double lowestY(RigidBody b) {
        double m = Double.POSITIVE_INFINITY;
        for (Vector3 v : b.hull.vertices()) m = Math.min(m, b.localToWorld(v).y());
        return m;
    }

    private static void run(PhysicsWorld w, double seconds) {
        for (int i = 0; i < Math.round(seconds / TICK); i++) w.step(TICK);
    }

    @Test
    void cubeFallsAndRestsOnFloor() {
        PhysicsWorld w = new PhysicsWorld(new PhysicsSettings(), GridWorld.floor());
        RigidBody b = cube(1, new Vector3(0.3, 4, 0.2), Quaternion.IDENTITY);
        b.restitution = 0.1;
        w.addBody(b);
        run(w, 4);
        assertEquals(0.0, lowestY(b), 0.02, "resting on the floor surface");
        assertEquals(0.5, b.position.y(), 0.02);
        assertTrue(b.isSleeping(), "settled bodies go to sleep");
        assertEquals(0.3, b.position.x(), 0.05, "no lateral drift");
    }

    @Test
    void tiltedCubeTopplesAndSettlesOnAFace() {
        PhysicsWorld w = new PhysicsWorld(new PhysicsSettings(), GridWorld.floor());
        Quaternion tilt = Quaternion.fromAxisAngle(new Vector3(1, 0, 0.3), 0.6);
        RigidBody b = cube(1, new Vector3(0, 2, 0), tilt);
        w.addBody(b);
        run(w, 6);
        assertEquals(0.0, lowestY(b), 0.03);
        assertEquals(0.5, b.position.y(), 0.03, "lying flat on a face");
        assertTrue(b.isSleeping());
    }

    @Test
    void restitutionControlsBounce() {
        double bouncy = maxReboundHeight(0.6);
        double dead = maxReboundHeight(0.0);
        assertTrue(bouncy > 0.5, "restitution 0.6 should rebound noticeably, got " + bouncy);
        assertTrue(dead < 0.05, "restitution 0 should not rebound, got " + dead);
    }

    private double maxReboundHeight(double restitution) {
        PhysicsWorld w = new PhysicsWorld(new PhysicsSettings(), GridWorld.floor());
        RigidBody b = cube(0.5, new Vector3(0, 3.25, 0), Quaternion.IDENTITY);
        b.restitution = restitution;
        w.addBody(b);
        boolean hit = false;
        double maxAfter = 0;
        for (int i = 0; i < 60; i++) {
            double vyBefore = b.velocity.y();
            w.step(TICK);
            // Impact detected by the velocity reversal (it can happen between two tick samples).
            if (vyBefore < -1 && b.velocity.y() > -0.5) hit = true;
            if (hit) maxAfter = Math.max(maxAfter, lowestY(b));
        }
        assertTrue(hit);
        return maxAfter;
    }

    @Test
    void frictionStopsSlidingNearAnalyticDistance() {
        PhysicsSettings s = new PhysicsSettings();
        s.linearDamping = 0;
        PhysicsWorld w = new PhysicsWorld(s, GridWorld.floor());
        RigidBody b = cube(0.5, new Vector3(-5, 0.25, 0.1), Quaternion.IDENTITY);
        b.friction = 0.6;
        b.velocity = new Vector3(5, 0, 0);
        w.addBody(b);
        run(w, 3);
        double mu = Math.sqrt(0.6 * 0.7);
        double expected = 25 / (2 * mu * 9.81);
        double travelled = b.position.x() + 5;
        assertEquals(expected, travelled, expected * 0.25, "stopping distance");
        assertTrue(b.velocity.length() < 0.1);
    }

    @Test
    void frictionlessSlideCrossesBlockSeamsWithoutSnagging() {
        PhysicsSettings s = new PhysicsSettings();
        s.linearDamping = 0;
        PhysicsWorld w = new PhysicsWorld(s, GridWorld.floor());
        RigidBody b = cube(0.5, new Vector3(-5, 0.25, 0.5), Quaternion.IDENTITY);
        b.friction = 0;
        b.velocity = new Vector3(3, 0, 0);
        w.addBody(b);
        run(w, 2);
        assertEquals(3, b.velocity.x(), 0.1);
        assertEquals(1, b.position.x(), 0.2);
        assertEquals(0.25, b.position.y(), 0.02);
    }

    @Test
    void angularMomentumIsConservedInFreeFlight() {
        PhysicsSettings s = new PhysicsSettings();
        s.gravity = Vector3.ZERO;
        s.angularDamping = 0;
        s.linearDamping = 0;
        PhysicsWorld w = new PhysicsWorld(s, GridWorld.floor());
        RigidBody b = cube(1, new Vector3(0, 10, 0), Quaternion.IDENTITY);
        b.angularVelocity = new Vector3(0, 3, 0);
        b.velocity = new Vector3(1, 0, 0);
        w.addBody(b);
        run(w, 2);
        assertEquals(3, b.angularVelocity.y(), 1e-9);
        assertEquals(2, b.position.x(), 1e-9, "linear momentum carries the body");
        // Orientation advanced by ~6 rad around Y: check a rotated point.
        Vector3 x = b.orientation.rotate(Vector3.UNIT_X);
        assertEquals(Math.cos(6), x.x(), 0.02);
    }

    @Test
    void cutCubeHalvesFallSettleAndDoNotInterpenetrate() {
        PhysicsWorld w = new PhysicsWorld(new PhysicsSettings(), GridWorld.floor());
        FragmentShape shape = FragmentShape.fromMesh(TestShapes.cube(1), null);
        Plane plane = Plane.throughPoint(new Vector3(1, 0.6, 0.2), new Vector3(0, 2, 0));
        List<Cutter.Piece> pieces = Cutter.cut(shape, new Vector3(0, 2, 0), Quaternion.fromAxisAngle(Vector3.UNIT_Y, 0.4),
                Vector3.ZERO, Vector3.ZERO, plane, SurfaceIds.cut(0), 1e-4);
        assertEquals(2, pieces.size());
        List<RigidBody> bodies = new ArrayList<>();
        double massBefore = 0;
        for (Cutter.Piece p : pieces) {
            RigidBody b = p.shape().createBody(2000, p.position(), p.orientation());
            massBefore += b.mass;
            bodies.add(b);
            w.addBody(b);
        }
        assertEquals(2000, massBefore, 1e-6, "mass is conserved by the cut");
        run(w, 8);
        for (RigidBody b : bodies) {
            assertTrue(lowestY(b) > -0.03 && lowestY(b) < 0.03, "piece resting on floor: " + lowestY(b));
            assertTrue(b.isSleeping(), "piece settled");
        }
        // No significant overlap between the halves: SAT penetration depth small.
        List<Contact> cs = new ArrayList<>();
        bodies.forEach(RigidBody::updateDerived);
        ContactGenerator.bodyVsBody(bodies.get(0), bodies.get(1), 0.0, 8, cs);
        for (Contact c : cs) assertTrue(c.depth < 0.03, "interpenetration " + c.depth);
    }

    @Test
    void sleepingBodyWakesWhenSupportIsRemoved() {
        GridWorld world = GridWorld.floor();
        PhysicsWorld w = new PhysicsWorld(new PhysicsSettings(), world);
        RigidBody b = cube(0.5, new Vector3(0.5, 0.25, 0.5), Quaternion.IDENTITY);
        w.addBody(b);
        run(w, 2);
        assertTrue(b.isSleeping());
        world.clear(0, -1, 0);
        run(w, 1);
        assertFalse(b.isSleeping());
        assertTrue(b.position.y() < 0, "falls into the hole");
    }

    @Test
    void energyNeverGrowsDuringTumble() {
        PhysicsWorld w = new PhysicsWorld(new PhysicsSettings(), GridWorld.floor());
        RigidBody b = cube(1, new Vector3(0, 3, 0), Quaternion.fromAxisAngle(new Vector3(1, 1, 0), 0.9));
        b.angularVelocity = new Vector3(2, -1, 4);
        b.restitution = 0.3;
        w.addBody(b);
        double e0 = b.kineticEnergy() + b.mass * 9.81 * b.position.y();
        double maxE = 0;
        for (int i = 0; i < 160; i++) {
            w.step(TICK);
            maxE = Math.max(maxE, b.kineticEnergy() + b.mass * 9.81 * b.position.y());
            assertTrue(b.position.isFinite());
        }
        assertTrue(maxE <= e0 * 1.02, "energy grew: " + maxE + " > " + e0);
    }

    @Test
    void staticBodiesHoldWhatRestsOnThemAndNeverMove() {
        // No terrain at all: a static cube floats at y = 2 and catches a dynamic cube dropped on it.
        PhysicsWorld w = new PhysicsWorld(new PhysicsSettings(), new GridWorld());
        RigidBody support = cube(1, new Vector3(0, 2, 0), Quaternion.IDENTITY);
        support.makeStatic();
        RigidBody box = cube(0.5, new Vector3(0.1, 4, -0.05), Quaternion.IDENTITY);
        box.restitution = 0.1;
        w.addBody(support);
        w.addBody(box);
        support.applyImpulse(new Vector3(0, 1e6, 0), support.position);
        support.wake();
        run(w, 4);
        assertEquals(new Vector3(0, 2, 0), support.position, "static bodies never move");
        assertTrue(support.isSleeping() && support.isStatic());
        assertEquals(2.5, lowestY(box), 0.02, "resting on top of the static body");
        assertTrue(box.isSleeping());
    }
}
