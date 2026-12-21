package dev.physicssaber.core.geometry;

import dev.physicssaber.core.math.Vector3;

import java.util.HashSet;
import java.util.Set;

/**
 * Builds triangulated test geometry for the geometry laboratory: cubes and unions of voxel cells.
 * Each exposed cell face becomes two triangles with 0..1 UVs (one texture repeat per cell),
 * tagged with the face's direction id from {@link SurfaceIds}.
 */
public final class TestShapes {
    private TestShapes() {}

    /** Axis-aligned cube of edge {@code size}, centred on the origin, built from size x size x size cells when size is integral. */
    public static TriMesh cube(double size) {
        return box(1, 1, 1, size).translated(new Vector3(-size / 2, -size / 2, -size / 2));
    }

    /** Box of nx*ny*nz cells, each of edge {@code cell}, with its minimum corner at the origin. */
    public static TriMesh box(int nx, int ny, int nz, double cell) {
        Set<Long> cells = new HashSet<>();
        for (int x = 0; x < nx; x++) for (int y = 0; y < ny; y++) for (int z = 0; z < nz; z++) cells.add(key(x, y, z));
        return voxels(cells, cell);
    }

    /**
     * A "U" made of 3x3x1 cells with the top-middle cell missing. Slicing it horizontally through
     * the arms yields two disconnected pieces on one side: a connected-component test case.
     */
    public static TriMesh uShape(double cell) {
        Set<Long> cells = new HashSet<>();
        for (int x = 0; x < 3; x++) cells.add(key(x, 0, 0));
        cells.add(key(0, 1, 0));
        cells.add(key(2, 1, 0));
        cells.add(key(0, 2, 0));
        cells.add(key(2, 2, 0));
        return voxels(cells, cell);
    }

    public static long key(int x, int y, int z) {
        return ((long) (x & 0x1FFFFF) << 42) | ((long) (y & 0x1FFFFF) << 21) | (z & 0x1FFFFF);
    }

    private static int kx(long k) { return (int) ((k >> 42) << 43 >> 43); }
    private static int ky(long k) { return (int) (((k >> 21) & 0x1FFFFF) << 43 >> 43); }
    private static int kz(long k) { return (int) ((k & 0x1FFFFF) << 43 >> 43); }

    /** Closed boundary mesh of a set of unit cells (keys from {@link #key}), scaled by {@code cell}. */
    public static TriMesh voxels(Set<Long> cells, double cell) {
        TriMeshBuilder b = new TriMeshBuilder(true);
        for (long k : cells) {
            int x = kx(k), y = ky(k), z = kz(k);
            if (!cells.contains(key(x, y - 1, z))) face(b, SurfaceIds.DOWN, x, y, z, cell);
            if (!cells.contains(key(x, y + 1, z))) face(b, SurfaceIds.UP, x, y, z, cell);
            if (!cells.contains(key(x, y, z - 1))) face(b, SurfaceIds.NORTH, x, y, z, cell);
            if (!cells.contains(key(x, y, z + 1))) face(b, SurfaceIds.SOUTH, x, y, z, cell);
            if (!cells.contains(key(x - 1, y, z))) face(b, SurfaceIds.WEST, x, y, z, cell);
            if (!cells.contains(key(x + 1, y, z))) face(b, SurfaceIds.EAST, x, y, z, cell);
        }
        return b.build();
    }

    // Corner offsets (counter-clockwise seen from outside) and UVs following Minecraft's block-face conventions.
    private static final int[][][] CORNERS = {
            {{0, 0, 0}, {1, 0, 0}, {1, 0, 1}, {0, 0, 1}}, // DOWN
            {{0, 1, 0}, {0, 1, 1}, {1, 1, 1}, {1, 1, 0}}, // UP
            {{1, 0, 0}, {0, 0, 0}, {0, 1, 0}, {1, 1, 0}}, // NORTH (-z)
            {{0, 0, 1}, {1, 0, 1}, {1, 1, 1}, {0, 1, 1}}, // SOUTH (+z)
            {{0, 0, 0}, {0, 0, 1}, {0, 1, 1}, {0, 1, 0}}, // WEST (-x)
            {{1, 0, 1}, {1, 0, 0}, {1, 1, 0}, {1, 1, 1}}, // EAST (+x)
    };
    private static final float[][][] UVS = {
            {{0, 1}, {1, 1}, {1, 0}, {0, 0}},
            {{0, 0}, {0, 1}, {1, 1}, {1, 0}},
            {{0, 1}, {1, 1}, {1, 0}, {0, 0}},
            {{0, 1}, {1, 1}, {1, 0}, {0, 0}},
            {{0, 1}, {1, 1}, {1, 0}, {0, 0}},
            {{0, 1}, {1, 1}, {1, 0}, {0, 0}},
    };

    private static void face(TriMeshBuilder b, int dir, int x, int y, int z, double cell) {
        int[] v = new int[4];
        for (int i = 0; i < 4; i++) {
            int[] c = CORNERS[dir][i];
            v[i] = b.addVertex((x + c[0]) * cell, (y + c[1]) * cell, (z + c[2]) * cell);
        }
        float[][] uv = UVS[dir];
        b.addTriangle(v[0], v[1], v[2], uv[0][0], uv[0][1], uv[1][0], uv[1][1], uv[2][0], uv[2][1], dir);
        b.addTriangle(v[0], v[2], v[3], uv[0][0], uv[0][1], uv[2][0], uv[2][1], uv[3][0], uv[3][1], dir);
    }
}
