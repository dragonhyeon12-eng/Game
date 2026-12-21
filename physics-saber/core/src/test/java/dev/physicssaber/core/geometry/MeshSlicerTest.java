package dev.physicssaber.core.geometry;

import dev.physicssaber.core.math.Vector3;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Random;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.*;

class MeshSlicerTest {
    private static final int CAP = SurfaceIds.cut(1);

    private static double volume(TriMesh m) { return m.isEmpty() ? 0 : MassProperties.of(m).volume(); }

    private static double cutArea(TriMesh m) {
        double a = 0;
        for (int t = 0; t < m.triangleCount(); t++) if (SurfaceIds.isCut(m.surface(t))) a += m.faceNormalScaled(t).length() / 2;
        return a;
    }

    @Test
    void inputShapesAreClosed() {
        assertTrue(MeshValidation.isClosedManifold(TestShapes.cube(1)));
        assertTrue(MeshValidation.isClosedManifold(TestShapes.uShape(1)));
        assertEquals(1.0, volume(TestShapes.cube(1)), 1e-12);
        assertEquals(7.0, volume(TestShapes.uShape(1)), 1e-12);
    }

    @Test
    void horizontalCutOfCubeGivesTwoClosedHalves() {
        TriMesh cube = TestShapes.cube(1);
        MeshSlicer.Result r = MeshSlicer.slice(cube, new Plane(Vector3.UNIT_Y, 0.1), CAP);
        assertTrue(r.intersected());
        assertFalse(r.capDegenerate());
        assertTrue(MeshValidation.isClosedManifold(r.positive()));
        assertTrue(MeshValidation.isClosedManifold(r.negative()));
        assertEquals(0.4, volume(r.positive()), 1e-9);
        assertEquals(0.6, volume(r.negative()), 1e-9);
        assertEquals(1.0, cutArea(r.positive()), 1e-9);
        assertEquals(1.0, cutArea(r.negative()), 1e-9);
        // Cap normal must face out of each half.
        for (int t = 0; t < r.positive().triangleCount(); t++) {
            if (SurfaceIds.isCut(r.positive().surface(t))) assertTrue(r.positive().faceNormalScaled(t).y() < 0);
        }
        for (int t = 0; t < r.negative().triangleCount(); t++) {
            if (SurfaceIds.isCut(r.negative().surface(t))) assertTrue(r.negative().faceNormalScaled(t).y() > 0);
        }
    }

    @Test
    void randomArbitraryAngleCutsConserveVolumeAndStayWatertight() {
        Random rnd = new Random(1234);
        TriMesh cube = TestShapes.box(2, 1, 3, 0.5); // 1 x 0.5 x 1.5 box made of several cells
        double total = volume(cube);
        for (int i = 0; i < 500; i++) {
            Vector3 n = new Vector3(rnd.nextGaussian(), rnd.nextGaussian(), rnd.nextGaussian());
            Vector3 p = new Vector3(rnd.nextDouble(), rnd.nextDouble() * 0.5, rnd.nextDouble() * 1.5);
            MeshSlicer.Result r = MeshSlicer.slice(cube, Plane.throughPoint(n, p), CAP);
            assertFalse(r.capDegenerate(), "degenerate cap at iteration " + i);
            assertTrue(MeshValidation.isClosedManifold(r.positive()), "positive not closed at " + i);
            assertTrue(MeshValidation.isClosedManifold(r.negative()), "negative not closed at " + i);
            assertEquals(total, volume(r.positive()) + volume(r.negative()), 1e-9);
            if (r.intersected()) assertEquals(cutArea(r.positive()), cutArea(r.negative()), 1e-9);
        }
    }

    @Test
    void planesThroughVerticesAndEdgesAreHandled() {
        TriMesh cube = TestShapes.box(1, 1, 1, 1);
        // Diagonal plane x = y contains two cube edges.
        MeshSlicer.Result diag = MeshSlicer.slice(cube, new Plane(new Vector3(1, -1, 0), 0), CAP);
        assertTrue(MeshValidation.isClosedManifold(diag.positive()));
        assertTrue(MeshValidation.isClosedManifold(diag.negative()));
        assertEquals(0.5, volume(diag.positive()), 1e-9);
        assertEquals(0.5, volume(diag.negative()), 1e-9);
        assertEquals(Math.sqrt(2), cutArea(diag.positive()), 1e-9);
        // Plane through three corners (cuts off one corner tetrahedron).
        MeshSlicer.Result corner = MeshSlicer.slice(cube, new Plane(new Vector3(1, 1, 1), 1), CAP);
        assertTrue(MeshValidation.isClosedManifold(corner.positive()));
        assertTrue(MeshValidation.isClosedManifold(corner.negative()));
        assertEquals(1.0 / 6.0, volume(corner.negative()), 1e-9);
        // Plane through a grid seam of a multi-cell box (many on-plane vertices).
        TriMesh box = TestShapes.box(2, 2, 2, 1);
        MeshSlicer.Result seam = MeshSlicer.slice(box, new Plane(Vector3.UNIT_X, 1), CAP);
        assertTrue(MeshValidation.isClosedManifold(seam.positive()));
        assertTrue(MeshValidation.isClosedManifold(seam.negative()));
        assertEquals(4.0, volume(seam.positive()), 1e-9);
        assertEquals(4.0, cutArea(seam.positive()), 1e-9);
    }

    @Test
    void planeCoincidentWithFaceDoesNotCreatePhantomVolume() {
        TriMesh cube = TestShapes.box(1, 1, 1, 1);
        MeshSlicer.Result r = MeshSlicer.slice(cube, new Plane(Vector3.UNIT_Y, 1), CAP);
        assertEquals(1.0, volume(r.positive()) + volume(r.negative()), 1e-9);
        assertEquals(1.0, Math.max(volume(r.positive()), volume(r.negative())), 1e-9);
        MeshSlicer.Result miss = MeshSlicer.slice(cube, new Plane(Vector3.UNIT_Y, 5), CAP);
        assertFalse(miss.intersected());
        assertTrue(miss.positive().isEmpty());
    }

    @Test
    void cuttingUShapeThroughArmsYieldsThreeComponents() {
        TriMesh u = TestShapes.uShape(1);
        MeshSlicer.Result r = MeshSlicer.slice(u, new Plane(Vector3.UNIT_Y, 1.5), CAP);
        List<TriMesh> top = ConnectedComponents.split(r.positive());
        List<TriMesh> bottom = ConnectedComponents.split(r.negative());
        assertEquals(2, top.size(), "two disconnected arm tips");
        assertEquals(1, bottom.size());
        for (TriMesh m : top) {
            assertTrue(MeshValidation.isClosedManifold(m));
            assertEquals(1.5, volume(m), 1e-9);
        }
        assertEquals(4.0, volume(bottom.get(0)), 1e-9);
    }

    @Test
    void ringCutProducesCapWithHole() {
        Set<Long> cells = new HashSet<>();
        for (int x = 0; x < 3; x++) for (int z = 0; z < 3; z++) if (!(x == 1 && z == 1)) cells.add(TestShapes.key(x, 0, z));
        TriMesh ring = TestShapes.voxels(cells, 1);
        MeshSlicer.Result r = MeshSlicer.slice(ring, new Plane(new Vector3(0.05, 1, -0.03), 0.5), CAP);
        assertFalse(r.capDegenerate());
        assertTrue(MeshValidation.isClosedManifold(r.positive()));
        assertTrue(MeshValidation.isClosedManifold(r.negative()));
        assertEquals(8.0, volume(r.positive()) + volume(r.negative()), 1e-9);
        assertEquals(1, ConnectedComponents.split(r.positive()).size());
        // Cross-section of the ring is 9 - 1 = 8 cells' worth of area, scaled by 1/cos(tilt).
        double cos = 1 / new Vector3(0.05, 1, -0.03).length();
        assertEquals(8.0 / cos, cutArea(r.positive()), 1e-6);
    }

    @Test
    void repeatedCutsProduceEightWatertightPieces() {
        List<TriMesh> pieces = new ArrayList<>(List.of(TestShapes.cube(1)));
        Plane[] planes = {
                Plane.throughPoint(new Vector3(1, 0.2, 0.1), Vector3.ZERO),
                Plane.throughPoint(new Vector3(-0.1, 1, 0.3), Vector3.ZERO),
                Plane.throughPoint(new Vector3(0.2, -0.3, 1), Vector3.ZERO)};
        int serial = 0;
        for (Plane p : planes) {
            List<TriMesh> next = new ArrayList<>();
            for (TriMesh m : pieces) {
                MeshSlicer.Result r = MeshSlicer.slice(m, p, SurfaceIds.cut(serial));
                next.addAll(ConnectedComponents.split(r.positive()));
                next.addAll(ConnectedComponents.split(r.negative()));
            }
            pieces = next;
            serial++;
        }
        assertEquals(8, pieces.size());
        double total = 0;
        for (TriMesh m : pieces) {
            assertTrue(MeshValidation.isClosedManifold(m));
            total += volume(m);
        }
        assertEquals(1.0, total, 1e-9);
    }

    @Test
    void cubeInertiaMatchesAnalyticValue() {
        MassProperties mp = MassProperties.of(TestShapes.box(1, 1, 1, 2).translated(new Vector3(10, 20, 30)));
        assertEquals(8.0, mp.volume(), 1e-9);
        assertEquals(11, mp.centroid().x(), 1e-9);
        assertEquals(21, mp.centroid().y(), 1e-9);
        double expected = 8.0 * (4 + 4) / 12.0;
        assertEquals(expected, mp.inertiaAboutCentroid().m00(), 1e-9);
        assertEquals(expected, mp.inertiaAboutCentroid().m11(), 1e-9);
        assertEquals(0, mp.inertiaAboutCentroid().m01(), 1e-9);
    }
}
