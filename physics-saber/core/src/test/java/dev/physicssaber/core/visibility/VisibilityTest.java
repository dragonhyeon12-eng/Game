package dev.physicssaber.core.visibility;

import dev.physicssaber.core.blade.BladeSwing;
import dev.physicssaber.core.collision.Aabb;
import dev.physicssaber.core.geometry.TestShapes;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class VisibilityTest {
    /** Boxes as solids; owner = the box. */
    private static RaySolids boxes(List<Aabb> cuttable, List<Aabb> obstacles) {
        return (o, d, maxT, out) -> {
            for (Aabb b : cuttable) { SolidInterval i = Visibility.boxInterval(o, d, b, maxT, SolidInterval.CUTTABLE, b); if (i != null) out.add(i); }
            for (Aabb b : obstacles) { SolidInterval i = Visibility.boxInterval(o, d, b, maxT, SolidInterval.OBSTACLE, b); if (i != null) out.add(i); }
        };
    }

    @Test
    void onlyTheFrontLayerOfASeparatedWallIsReachable() {
        // Three one-block-thick layers along +z at z = 2, 4, 6 with air gaps; eye at origin looking +z.
        Aabb front = new Aabb(-3, -3, 2, 3, 3, 3), middle = new Aabb(-3, -3, 4, 3, 3, 5), back = new Aabb(-3, -3, 6, 3, 3, 7);
        RaySolids s = boxes(List.of(front, middle, back), List.of());
        Vector3 eye = Vector3.ZERO;
        assertTrue(Visibility.reachable(s, eye, new Vector3(0.5, 0.2, 2.5), 10));
        assertTrue(Visibility.reachable(s, eye, new Vector3(-1, 1, 2.99), 10), "through the whole front layer");
        assertFalse(Visibility.reachable(s, eye, new Vector3(0.5, 0.2, 4.5), 10), "middle layer is behind a gap");
        assertFalse(Visibility.reachable(s, eye, new Vector3(0.5, 0.2, 6.5), 10), "back layer is behind two gaps");
        Visibility.Run run = Visibility.firstRun(s, eye, Vector3.UNIT_Z, 10);
        assertEquals(List.of(front), run.members());
    }

    @Test
    void inAThreeLayerWallOnlyTheFrontLayerIsExposed() {
        // Three touching one-block layers: one solid run, but the blade only goes one block deep.
        Aabb a = new Aabb(-3, -3, 2, 3, 3, 3), b = new Aabb(-3, -3, 3, 3, 3, 4), c = new Aabb(-3, -3, 4, 3, 3, 5);
        RaySolids s = boxes(List.of(a, b, c), List.of());
        Vector3 eye = Vector3.ZERO;
        assertTrue(Visibility.reachable(s, eye, new Vector3(0, 0, 2.5), 10, 1.0), "front layer");
        assertFalse(Visibility.reachable(s, eye, new Vector3(0, 0, 3.5), 10, 1.0), "middle layer is covered by the front one");
        assertFalse(Visibility.reachable(s, eye, new Vector3(0, 0, 4.5), 10, 1.0), "back layer");
        // A slanting look travels further through the front layer, but it is still the front layer.
        assertTrue(Visibility.reachable(s, eye, new Vector3(2.4, 0, 2.9), 10, 1.0), "oblique ray, front layer");
        assertFalse(Visibility.reachable(s, eye, new Vector3(2.4, 0, 3.2), 10, 1.0), "oblique ray, middle layer");
        // Without the depth limit the whole run is reachable, still bounded by reach.
        assertTrue(Visibility.reachable(s, eye, new Vector3(0, 0, 4.5), 10));
        assertFalse(Visibility.reachable(s, eye, new Vector3(0, 0, 4.5), 4.0), "beyond the blade's reach");
    }

    @Test
    void entryNormalsComeFromTheSurfaceTheRayEnters() {
        Aabb box = new Aabb(-1, -1, 2, 1, 1, 3);
        SolidInterval i = Visibility.boxInterval(Vector3.ZERO, Vector3.UNIT_Z, box, 10, SolidInterval.CUTTABLE, null);
        assertEquals(new Vector3(0, 0, -1), i.normalIn());
        assertNull(Visibility.boxInterval(new Vector3(0, 0, 2.5), Vector3.UNIT_Z, box, 10, SolidInterval.CUTTABLE, null).normalIn(),
                "ray starting inside has no entry surface");
        List<SolidInterval> out = new ArrayList<>();
        Visibility.rayMesh(Vector3.ZERO, Vector3.UNIT_Z, 10, TestShapes.cube(1), new Vector3(0, 0, 3), Quaternion.IDENTITY,
                SolidInterval.CUTTABLE, null, out);
        assertEquals(0, out.get(0).normalIn().distance(new Vector3(0, 0, -1)), 1e-9);
    }

    @Test
    void openingsLetTheBladeThroughToGeometryBehind() {
        // Front wall with a window (x in [-1, 1] open), back wall behind it.
        List<Aabb> walls = List.of(new Aabb(-4, -3, 2, -1, 3, 3), new Aabb(1, -3, 2, 4, 3, 3), new Aabb(-4, -3, 5, 4, 3, 6));
        RaySolids s = boxes(walls, List.of());
        assertTrue(Visibility.reachable(s, Vector3.ZERO, new Vector3(0, 0, 5.5), 10), "seen through the window");
        assertFalse(Visibility.reachable(s, Vector3.ZERO, new Vector3(3, 0, 5.5), 10), "hidden behind the wall beside the window");
    }

    @Test
    void obstaclesStopTheBlade() {
        Aabb stone = new Aabb(-1, -1, 2, 1, 1, 3), chest = new Aabb(-1, -1, 3, 1, 1, 4), stone2 = new Aabb(-1, -1, 4, 1, 1, 5);
        RaySolids s = boxes(List.of(stone, stone2), List.of(chest));
        assertTrue(Visibility.reachable(s, Vector3.ZERO, new Vector3(0, 0, 2.5), 10));
        assertFalse(Visibility.reachable(s, Vector3.ZERO, new Vector3(0, 0, 4.5), 10), "behind an obstacle in the same run");
        RaySolids blocked = boxes(List.of(stone2), List.of(chest));
        assertFalse(Visibility.reachable(blocked, Vector3.ZERO, new Vector3(0, 0, 4.5), 10), "obstacle in front");
    }

    @Test
    void meshIntervalsMatchTheBoxTheyDescribe() {
        // Unit cube mesh centred on (0, 0, 3), rotated 30 degrees about Y.
        Quaternion q = Quaternion.fromAxisAngle(Vector3.UNIT_Y, Math.toRadians(30));
        List<SolidInterval> out = new ArrayList<>();
        Visibility.rayMesh(Vector3.ZERO, Vector3.UNIT_Z, 10, TestShapes.cube(1), new Vector3(0, 0, 3), q, SolidInterval.CUTTABLE, "cube", out);
        assertEquals(1, out.size());
        double half = 0.5 / Math.cos(Math.toRadians(30));
        assertEquals(3 - half, out.get(0).tIn(), 1e-9);
        assertEquals(3 + half, out.get(0).tOut(), 1e-9);
        // A ray through edges and vertices of a multi-cell mesh still yields one stretch.
        out.clear();
        Visibility.rayMesh(new Vector3(1, 1, -1), Vector3.UNIT_Z, 10, TestShapes.box(2, 2, 2, 1), Vector3.ZERO, Quaternion.IDENTITY,
                SolidInterval.CUTTABLE, null, out);
        assertEquals(1, out.size());
        assertEquals(1, out.get(0).tIn(), 1e-9);
        assertEquals(3, out.get(0).tOut(), 1e-9);
    }

    @Test
    void swingPlaneContainsViewAndTravelDirections() {
        Vector3 eye = new Vector3(1, 2, 3), look = new Vector3(0.3, -0.2, 1).normalize();
        for (double a = -Math.PI; a < Math.PI; a += 0.4) {
            BladeSwing s = BladeSwing.fromScreenAngle(eye, look, a, 5, Math.toRadians(70));
            assertEquals(0, s.plane().signedDistance(eye), 1e-9);
            assertEquals(0, s.plane().normal().dot(look), 1e-9);
            assertEquals(0, s.plane().normal().dot(s.travel()), 1e-9);
            assertTrue(s.inFan(eye.addScaled(s.direction(0.5), 3), 1e-6));
            assertFalse(s.inFan(eye.addScaled(s.direction(1.4), 3), 1e-6), "outside the arc");
            assertFalse(s.inFan(eye.addScaled(look, 6), 1e-6), "beyond reach");
        }
        // Horizontal mouse motion gives a horizontal cut; vertical motion a vertical one.
        BladeSwing h = BladeSwing.fromScreenAngle(eye, Vector3.UNIT_Z, BladeSwing.screenAngleOfMotion(20, 0, 2), 5, 1);
        assertEquals(1, Math.abs(h.plane().normal().y()), 1e-9);
        BladeSwing v = BladeSwing.fromScreenAngle(eye, Vector3.UNIT_Z, BladeSwing.screenAngleOfMotion(0, -20, 2), 5, 1);
        assertEquals(0, v.plane().normal().y(), 1e-9);
        assertTrue(v.travel().y() > 0.99, "looking up moves the blade up");
        assertTrue(Double.isNaN(BladeSwing.screenAngleOfMotion(0.5, 0.5, 2)), "too little motion");
        // The fan's rays are no farther apart than asked at full reach.
        List<Vector3> fan = h.fan(0.1);
        assertTrue(fan.get(0).sub(fan.get(1)).length() * 5 <= 0.1 + 1e-9);
    }
}
