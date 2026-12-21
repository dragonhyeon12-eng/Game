package dev.physicssaber.core.geometry;

import dev.physicssaber.core.math.Vector3;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class CutSurfaceStatsTest {
    @Test
    void capAreaAndCentroidOfHorizontalCut() {
        TriMesh cube = TestShapes.cube(1.0);
        Vector3[] mm = cube.boundsMinMax();
        Vector3 mid = mm[0].add(mm[1]).scale(0.5);
        MeshSlicer.Result r = MeshSlicer.slice(cube, Plane.throughPoint(Vector3.UNIT_Y, mid.add(0, 0.2, 0)), SurfaceIds.cut(7));
        assertTrue(CutSurfaceStats.of(cube).isEmpty());
        List<CutSurfaceStats> stats = CutSurfaceStats.of(r.positive());
        assertEquals(1, stats.size());
        CutSurfaceStats s = stats.get(0);
        assertEquals(7, s.serial());
        assertEquals(1.0, s.area(), 1e-9);
        assertEquals(mid.x(), s.centroid().x(), 1e-9);
        assertEquals(mid.y() + 0.2, s.centroid().y(), 1e-9);
        assertEquals(mid.z(), s.centroid().z(), 1e-9);
        // The positive half lies above the plane, so its cap faces down (outward).
        assertEquals(-1, s.normal().y(), 1e-9);
        assertEquals(1, CutSurfaceStats.of(r.negative()).get(0).normal().y(), 1e-9);
        assertEquals(Math.sqrt(0.5), s.radius(), 1e-9); // unit square cap: centre to corner
    }

    @Test
    void diagonalCutAreaMatchesGeometry() {
        TriMesh cube = TestShapes.cube(1.0);
        Vector3[] mm = cube.boundsMinMax();
        Vector3 mid = mm[0].add(mm[1]).scale(0.5);
        MeshSlicer.Result r = MeshSlicer.slice(cube, Plane.throughPoint(new Vector3(1, 1, 0), mid), SurfaceIds.cut(1));
        assertEquals(Math.sqrt(2), CutSurfaceStats.of(r.negative()).get(0).area(), 1e-9);
    }
}
