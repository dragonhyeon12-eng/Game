package dev.physicssaber.core.structure;

import dev.physicssaber.core.blade.BladeSwing;
import dev.physicssaber.core.collision.Aabb;
import dev.physicssaber.core.geometry.MassProperties;
import dev.physicssaber.core.geometry.MeshValidation;
import dev.physicssaber.core.geometry.SurfaceIds;
import dev.physicssaber.core.geometry.TriMesh;
import dev.physicssaber.core.math.Vector3;
import org.junit.jupiter.api.Test;

import java.util.Arrays;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.*;

class StructureCutTest {
    static final int STONE = 1, BRICK = 2, SLAB = 3, GRASS = 4;
    static final StructureSlicer.Settings SETTINGS = new StructureSlicer.Settings(1.0, 4, 400_000, 512);
    static final double REACH = 8, HALF_ARC = Math.toRadians(75);
    static final Vector3 LOOK_SOUTH = new Vector3(0, 0, 1);

    /** A tiny mutable world: explicit blocks, optional ground (y below groundTop is grass). */
    static final class World implements BlockSource {
        final Map<Long, BlockSample> blocks = new HashMap<>();
        final Integer groundTop;

        World(Integer groundTop) { this.groundTop = groundTop; }

        static long key(int x, int y, int z) { return ((long) x & 0x1FFFFF) | (((long) y & 0x1FFFFF) << 21) | (((long) z & 0x1FFFFF) << 42); }

        World set(int x, int y, int z, BlockSample s) { blocks.put(key(x, y, z), s); return this; }

        World box(int x0, int y0, int z0, int x1, int y1, int z1, BlockSample s) {
            for (int x = x0; x < x1; x++) for (int y = y0; y < y1; y++) for (int z = z0; z < z1; z++) set(x, y, z, s);
            return this;
        }

        @Override
        public BlockSample sample(int x, int y, int z) {
            BlockSample s = blocks.get(key(x, y, z));
            if (s != null) return s;
            return groundTop != null && y < groundTop ? BlockSample.cube(GRASS) : BlockSample.EMPTY;
        }

        /** Applies a cut result: blocks removed, static stubs occupy their space as immovable geometry. */
        void apply(StructureSlicer.Result r) {
            for (int i = 0; i < r.removedBlocks().length; i += 3) set(r.removedBlocks()[i], r.removedBlocks()[i + 1], r.removedBlocks()[i + 2], BlockSample.EMPTY);
            for (StructureSlicer.Piece p : r.statics())
                for (int i = 0; i < p.blocks().length; i += 3) set(p.blocks()[i], p.blocks()[i + 1], p.blocks()[i + 2], BlockSample.obstacle(BlockSample.FULL_CUBE));
        }

        double volumeOfBlocks(int x0, int y0, int z0, int x1, int y1, int z1) {
            double v = 0;
            for (int x = x0; x < x1; x++) for (int y = y0; y < y1; y++) for (int z = z0; z < z1; z++) {
                BlockSample s = blocks.get(key(x, y, z));
                if (s == null || !s.isCuttable()) continue;
                for (Aabb b : s.boxes()) v += (b.maxX() - b.minX()) * (b.maxY() - b.minY()) * (b.maxZ() - b.minZ());
            }
            return v;
        }
    }

    static StructureSlicer.Result swing(World w, Vector3 eye, double screenDegrees) {
        return swing(w, eye, screenDegrees, REACH);
    }

    static StructureSlicer.Result swing(World w, Vector3 eye, double screenDegrees, double reach) {
        BladeSwing s = BladeSwing.fromScreenAngle(eye, LOOK_SOUTH, Math.toRadians(screenDegrees), reach, HALF_ARC);
        return StructureSlicer.slice(w, s, SETTINGS, null, 7);
    }

    static double volume(TriMesh m) { return MassProperties.of(m).volume(); }

    static double cutArea(TriMesh m) {
        double a = 0;
        for (int t = 0; t < m.triangleCount(); t++) if (SurfaceIds.isCut(m.surface(t))) a += m.faceNormalScaled(t).length() / 2;
        return a;
    }

    static void assertSolid(StructureSlicer.Piece p) {
        assertTrue(MeshValidation.isClosedManifold(p.mesh()), "closed manifold mesh");
        assertTrue(volume(p.mesh()) > 0, "positive volume");
    }

    // ------------------------------------------------------------------ first deliverable

    @Test
    void diagonalSwingSeparatesAMultiBlockWallIntoOneIntactPiece() {
        // A 5x5 one-block-thick brick wall standing on the ground (blocks x 0..4, y 1..5, z 0).
        World w = new World(1).box(0, 1, 0, 5, 6, 1, BlockSample.cube(BRICK));
        // Eye 3 blocks in front of the wall's centre; a 135-degree swing puts the plane on the wall's
        // diagonal y = x + 1, exactly through grid vertices (the degenerate case).
        StructureSlicer.Result r = swing(w, new Vector3(2.5, 3.5, -3), 135);
        assertEquals(StructureCut.Outcome.SEPARATED, r.outcome());
        assertEquals(1, r.free().size(), "one piece, not shattered into blocks");
        StructureSlicer.Piece piece = r.free().get(0);
        assertSolid(piece);
        assertEquals(15, piece.blockCount(), "10 whole blocks + 5 diagonal halves in one body");
        assertEquals(12.5, volume(piece.mesh()), 1e-9, "the triangle above the diagonal");
        assertArrayEquals(new double[]{12.5}, piece.materialVolumes(), 1e-9, "all of it brick");
        assertEquals(5 * Math.sqrt(2), cutArea(piece.mesh()), 1e-9, "one flat cut face along the diagonal");
        // World edit: the 15 blocks are removed; the 5 lower halves of diagonal blocks stay as static stubs.
        assertEquals(15 * 3, r.removedBlocks().length);
        assertEquals(5, r.statics().size());
        double stubs = 0;
        for (StructureSlicer.Piece s : r.statics()) { assertSolid(s); stubs += volume(s.mesh()); }
        assertEquals(2.5, stubs, 1e-9);
        // Nothing duplicated or lost: free + stubs + untouched blocks = the wall.
        w.apply(r);
        assertEquals(25, volume(piece.mesh()) + stubs + w.volumeOfBlocks(0, 1, 0, 5, 6, 1), 1e-9);
        // The ground was crossed by the plane too, but it is anchored: unchanged.
        assertEquals(BlockSample.cube(GRASS), w.sample(-1, 0, 0));
    }

    @Test
    void originalFacesKeepTheirBlockMaterialDirectionAndUvs() {
        World w = new World(1).box(0, 1, 0, 5, 6, 1, BlockSample.cube(BRICK));
        StructureSlicer.Piece piece = swing(w, new Vector3(2.5, 3.5, -3), 135).free().get(0);
        TriMesh m = piece.mesh();
        assertArrayEquals(new int[]{BRICK}, piece.palette());
        Set<Integer> faces = new HashSet<>();
        for (int t = 0; t < m.triangleCount(); t++) {
            int s = m.surface(t);
            assertEquals(0, SurfaceIds.material(s));
            if (SurfaceIds.isCut(s)) { assertEquals(7, SurfaceIds.cutSerial(s)); continue; }
            faces.add(SurfaceIds.face(s));
            Vector3 normal = m.faceNormalScaled(t).normalize();
            Vector3 expected = switch (SurfaceIds.face(s)) {
                case SurfaceIds.DOWN -> new Vector3(0, -1, 0); case SurfaceIds.UP -> new Vector3(0, 1, 0);
                case SurfaceIds.NORTH -> new Vector3(0, 0, -1); case SurfaceIds.SOUTH -> new Vector3(0, 0, 1);
                case SurfaceIds.WEST -> new Vector3(-1, 0, 0); default -> new Vector3(1, 0, 0);
            };
            assertEquals(0, normal.distance(expected), 1e-9, "face id matches its normal");
            for (int c = 0; c < 3; c++) {
                assertTrue(m.u(t, c) >= -1e-6 && m.u(t, c) <= 1 + 1e-6 && m.v(t, c) >= -1e-6 && m.v(t, c) <= 1 + 1e-6, "block-local UVs");
            }
        }
        assertEquals(Set.of(SurfaceIds.UP, SurfaceIds.NORTH, SurfaceIds.SOUTH, SurfaceIds.WEST), faces,
                "the upper-left triangle shows its top, front, back and left faces");
    }

    // ------------------------------------------------------------------ surface-limited cutting

    @Test
    void inAThreeLayerWallOnlyTheFrontLayerIsCut() {
        World w = new World(1).box(0, 1, 0, 5, 6, 3, BlockSample.cube(STONE));
        StructureSlicer.Result r = swing(w, new Vector3(2.5, 3.5, -3), 135);
        StructureCut cut = r.cut();
        assertTrue(cut.splitCells() >= 5, "the front layer is cut along the diagonal: " + cut.splitCells());
        StructureGrid g = cut.grid();
        for (int c = 0; c < g.cellCount(); c++) {
            if (!cut.isSplit(c)) continue;
            int bz = g.originZ + g.blockZ(g.cellBlock(c));
            int by = g.originY + g.blockY(g.cellBlock(c));
            if (by >= 1) assertEquals(0, bz, "only the front layer (z = 0) of the wall is split");
        }
        for (int c = 0; c < g.cellCount(); c++) {
            if (!g.isFilled(c) || !cut.isCrossed(c)) continue;
            int bz = g.originZ + g.blockZ(g.cellBlock(c)), by = g.originY + g.blockY(g.cellBlock(c));
            if (by >= 1 && bz > 0) assertFalse(cut.isSplit(c), "middle and back layers keep their geometry");
        }
        // The cut front layer is still held by the layers behind it: nothing comes loose.
        assertEquals(StructureCut.Outcome.NO_SEPARATION, r.outcome());
        assertTrue(r.free().isEmpty());
        assertEquals(0, r.removedBlocks().length, "the world is unchanged");
    }

    @Test
    void geometryBehindAGapIsKeptUntilACutExposesIt() {
        // Front wall z = 0, air gap at z = 1..2, back wall z = 3.
        World w = new World(1)
                .box(0, 1, 0, 5, 6, 1, BlockSample.cube(BRICK))
                .box(0, 1, 3, 5, 6, 4, BlockSample.cube(STONE));
        Vector3 eye = new Vector3(2.5, 3.5, -3);
        StructureSlicer.Result first = swing(w, eye, 135);
        assertEquals(1, first.free().size());
        assertArrayEquals(new int[]{BRICK}, first.free().get(0).palette(), "only the front wall comes loose");
        for (int i = 2; i < first.removedBlocks().length; i += 3) assertEquals(0, first.removedBlocks()[i], "nothing removed from the back wall");
        w.apply(first);
        // The front wall's upper-left triangle is gone. A swing along y = x + 3 runs through that
        // opening: before the first cut it would have met the front wall; now it reaches the back wall.
        Vector3 eye2 = new Vector3(1.5, 4.5, -3);
        StructureSlicer.Result second = swing(w, eye2, 135);
        assertEquals(StructureCut.Outcome.SEPARATED, second.outcome());
        assertEquals(1, second.free().size());
        assertArrayEquals(new int[]{STONE}, second.free().get(0).palette(), "the newly exposed back wall is cut");
        assertSolid(second.free().get(0));
        assertEquals(4.5, volume(second.free().get(0).mesh()), 1e-9, "triangle (0,3) (0,6) (3,6) of the back wall");
        World fresh = new World(1)
                .box(0, 1, 0, 5, 6, 1, BlockSample.cube(BRICK))
                .box(0, 1, 3, 5, 6, 4, BlockSample.cube(STONE));
        assertArrayEquals(new int[]{BRICK}, swing(fresh, eye2, 135).free().get(0).palette(), "before, the front wall took the cut");
    }

    @Test
    void theOccludedArmOfAUShapeKeepsItsGeometry() {
        // U lying on its side: base along z at y = 1, arms rising at z = 0 (front) and z = 3 (back).
        World w = new World(1)
                .box(0, 1, 0, 1, 2, 4, BlockSample.cube(STONE))
                .box(0, 2, 0, 1, 6, 1, BlockSample.cube(STONE))
                .box(0, 2, 3, 1, 6, 4, BlockSample.cube(STONE));
        // Horizontal swing at y = 3.5: the plane passes through both arms; the back arm is hidden.
        StructureSlicer.Result r = swing(w, new Vector3(0.5, 3.5, -3), 0);
        assertEquals(1, r.free().size(), "only the front arm's top comes off");
        assertEquals(2.5, volume(r.free().get(0).mesh()), 1e-9, "front arm above y = 3.5 (3.5 .. 6)");
        for (int i = 2; i < r.removedBlocks().length; i += 3) assertEquals(0, r.removedBlocks()[i]);
        StructureGrid g = r.cut().grid();
        for (int c = 0; c < g.cellCount(); c++) {
            if (r.cut().isCrossed(c) && g.originZ + g.blockZ(g.cellBlock(c)) == 3) assertFalse(r.cut().isSplit(c), "back arm intact");
        }
    }

    @Test
    void aSwingThatDoesNotReachAcrossLeavesASlitAndChangesNothing() {
        // A wide wall; with a short reach the horizontal cut covers only its middle.
        World w = new World(1).box(-6, 1, 0, 7, 6, 1, BlockSample.cube(STONE));
        StructureSlicer.Result r = swing(w, new Vector3(0.5, 3.5, -3), 0, 4.0);
        assertTrue(r.cut().splitCells() > 0, "part of the wall is cut");
        assertEquals(StructureCut.Outcome.NO_SEPARATION, r.outcome(), "the upper part still hangs on at both ends");
        assertEquals(0, r.removedBlocks().length);
    }

    // ------------------------------------------------------------------ geometry cases

    @Test
    void anAxisAlignedCutAlongBlockFacesOpensThoseFaces() {
        World w = new World(1).box(0, 1, 0, 3, 6, 1, BlockSample.cube(STONE));
        // Eye exactly at y = 4: the horizontal plane runs along the faces between rows 3 and 4.
        StructureSlicer.Result r = swing(w, new Vector3(1.5, 4, -3), 0);
        assertEquals(StructureCut.Outcome.SEPARATED, r.outcome());
        assertEquals(0, r.cut().splitCells(), "no cell is crossed, faces are opened instead");
        assertEquals(1, r.free().size());
        StructureSlicer.Piece top = r.free().get(0);
        assertSolid(top);
        assertEquals(6, volume(top.mesh()), 1e-9, "rows y = 4 and 5");
        assertEquals(3, cutArea(top.mesh()), 1e-9, "the opened faces are hot cut faces");
        assertTrue(r.statics().isEmpty(), "whole blocks: no stubs");
        assertEquals(6 * 3, r.removedBlocks().length);
    }

    @Test
    void mixedMaterialsAndSlabsFormOneConformingMesh() {
        Aabb lower = new Aabb(0, 0, 0, 1, 0.5, 1);
        World w = new World(1)
                .box(0, 1, 0, 4, 4, 1, BlockSample.cube(STONE))
                .box(0, 4, 0, 4, 5, 1, BlockSample.cuttable(SLAB, List.of(lower)))
                .box(1, 2, 0, 3, 3, 1, BlockSample.cube(BRICK));
        double total = w.volumeOfBlocks(0, 1, 0, 4, 5, 1);
        assertEquals(12 + 2, total, 1e-9);
        StructureSlicer.Result r = swing(w, new Vector3(2.1, 2.9, -3), 150);
        assertEquals(StructureCut.Outcome.SEPARATED, r.outcome());
        assertEquals(1, r.free().size());
        StructureSlicer.Piece piece = r.free().get(0);
        assertSolid(piece);
        Set<Integer> mats = new HashSet<>();
        for (int m : piece.palette()) mats.add(m);
        assertEquals(Set.of(STONE, BRICK, SLAB), mats, "one body, three materials");
        assertEquals(volume(piece.mesh()), Arrays.stream(piece.materialVolumes()).sum(), 1e-9, "material volumes add up to the piece");
        for (double v : piece.materialVolumes()) assertTrue(v > 0, "every palette material has volume");
        double stubs = r.statics().stream().mapToDouble(s -> { assertSolid(s); return volume(s.mesh()); }).sum();
        w.apply(r);
        assertEquals(total, volume(piece.mesh()) + stubs + w.volumeOfBlocks(0, 1, 0, 4, 5, 1), 1e-9, "volume conserved");
        // Every triangle's palette index resolves, and cut faces only appear on the plane.
        TriMesh m = piece.mesh();
        for (int t = 0; t < m.triangleCount(); t++) {
            assertTrue(SurfaceIds.material(m.surface(t)) < piece.palette().length);
            if (!SurfaceIds.isCut(m.surface(t))) continue;
            for (int c = 0; c < 3; c++)
                assertEquals(0, r.cut().worldPlane().signedDistance(m.corner(t, c).add(piece.origin())), 1e-9);
        }
    }

    @Test
    void aPieceHeldByAnObstacleStaysPut() {
        World w = new World(1).box(0, 1, 0, 5, 6, 1, BlockSample.cube(BRICK));
        w.set(-1, 5, 0, BlockSample.obstacle(BlockSample.FULL_CUBE)); // e.g. a chest bolted on at the top left
        StructureSlicer.Result r = swing(w, new Vector3(2.5, 3.5, -3), 135);
        assertTrue(r.cut().splitCells() > 0);
        assertEquals(StructureCut.Outcome.NO_SEPARATION, r.outcome());
    }

    @Test
    void obstaclesInFrontStopTheBlade() {
        World w = new World(1).box(0, 1, 0, 5, 6, 1, BlockSample.cube(BRICK));
        w.box(0, 1, -1, 5, 6, 0, BlockSample.obstacle(BlockSample.FULL_CUBE)); // an uncuttable skin in front
        StructureSlicer.Result r = swing(w, new Vector3(2.5, 3.5, -3), 135);
        assertTrue(r.free().isEmpty());
        StructureGrid g = r.cut().grid();
        for (int c = 0; c < g.cellCount(); c++) {
            if (!r.cut().isSplit(c)) continue;
            int b = g.cellBlock(c);
            assertFalse(g.originY + g.blockY(b) >= 1 && g.originZ + g.blockZ(b) == 0, "the wall behind the obstacle is not cut");
        }
    }

    @Test
    void aFloatingPlatformFallsOnlyWhenCutThrough() {
        World w = new World(null).box(0, 3, 0, 5, 4, 3, BlockSample.cube(STONE));
        Vector3 eye = new Vector3(2.5, 6, -1.5);
        // Look down at the platform; a vertical swing across it.
        BladeSwing through = BladeSwing.fromScreenAngle(eye, new Vector3(0, -1, 1).normalize(), Math.toRadians(90), REACH, HALF_ARC);
        StructureSlicer.Result r = StructureSlicer.slice(w, through, SETTINGS, null, 1);
        assertEquals(StructureCut.Outcome.SEPARATED, r.outcome());
        assertEquals(2, r.free().size(), "both halves of a floating platform fall");
        // With a short reach the cut stops inside the platform: a slit, and it stays up.
        BladeSwing shortSwing = BladeSwing.fromScreenAngle(eye, new Vector3(0, -1, 1).normalize(), Math.toRadians(90), 3.6, HALF_ARC);
        StructureSlicer.Result slit = StructureSlicer.slice(w, shortSwing, SETTINGS, null, 1);
        assertTrue(slit.cut().splitCells() > 0);
        assertEquals(StructureCut.Outcome.NO_SEPARATION, slit.outcome());
    }

    @Test
    void oversizedPiecesStayInPlace() {
        World w = new World(1).box(0, 1, 0, 5, 6, 1, BlockSample.cube(BRICK));
        BladeSwing s = BladeSwing.fromScreenAngle(new Vector3(2.5, 3.5, -3), LOOK_SOUTH, Math.toRadians(135), REACH, HALF_ARC);
        StructureSlicer.Result r = StructureSlicer.slice(w, s, new StructureSlicer.Settings(1.0, 4, 400_000, 10), null, 1);
        assertEquals(StructureCut.Outcome.NO_SEPARATION, r.outcome());
        assertEquals(1, r.cut().oversizedPieces());
    }

    @Test
    void tooComplexRegionsAreRefusedNotApproximated() {
        World w = new World(1).box(0, 1, 0, 5, 6, 1, BlockSample.cube(BRICK));
        BladeSwing s = BladeSwing.fromScreenAngle(new Vector3(2.5, 3.5, -3), LOOK_SOUTH, Math.toRadians(135), REACH, HALF_ARC);
        StructureSlicer.Result r = StructureSlicer.slice(w, s, new StructureSlicer.Settings(1.0, 4, 1000, 512), null, 1);
        assertEquals(StructureSlicer.Status.REGION_TOO_COMPLEX, r.status());
        assertEquals(0, r.removedBlocks().length);
    }

    @Test
    void gridBreakpointsFollowBoxBoundaries() {
        World w = new World(null).set(0, 0, 0, BlockSample.cuttable(SLAB, List.of(new Aabb(0, 0, 0, 1, 0.5, 1))))
                .set(1, 0, 0, BlockSample.cube(STONE));
        StructureGrid g = StructureGrid.build(w, 0, 0, 0, 2, 1, 1, 1000);
        assertEquals(2, g.nx);
        assertEquals(2, g.ny, "the slab's top at y = 0.5 splits the whole row");
        assertEquals(1, g.nz);
        assertEquals(0.5, g.y(1), 0);
        assertTrue(g.isFilled(g.cellIndex(0, 0, 0)));
        assertFalse(g.isFilled(g.cellIndex(0, 1, 0)), "above the slab is empty");
        assertTrue(g.isFilled(g.cellIndex(1, 1, 0)), "the cube fills both of its cells");
        assertEquals(g.cellBlock(g.cellIndex(1, 0, 0)), g.cellBlock(g.cellIndex(1, 1, 0)));
        assertTrue(Arrays.stream(new int[]{g.cellMaterial(g.cellIndex(0, 0, 0))}).allMatch(m -> m == SLAB));
    }
}
