package dev.physicssaber.core.structure;

import dev.physicssaber.core.collision.Aabb;

import java.util.Arrays;

/**
 * Unified geometry of a bounded region of blocks: a non-uniform rectilinear grid whose breakpoints
 * along each axis are every block boundary plus every box boundary of the cuttable blocks in the
 * region. Each grid cell is empty, an obstacle, or filled by exactly one cuttable block.
 * <p>
 * Because breakpoints are shared across the whole region, neighbouring cells always share complete
 * faces, so meshes built from cells are conforming (no T-junctions) whatever mix of cubes, slabs,
 * stairs or walls the structure is made of. For an all-cube structure there is exactly one cell per
 * block.
 * <p>
 * Coordinates inside the grid are local: block {@code (originX, originY, originZ)} has its minimum
 * corner at local {@code (0, 0, 0)}. That keeps magnitudes small for exact geometry far from the
 * world origin.
 */
public final class StructureGrid {
    public static final int CELL_EMPTY = -1, CELL_OBSTACLE = -2;
    /** Breakpoints closer than this are the same breakpoint. */
    public static final double BREAK_EPSILON = 1e-6;

    public final int originX, originY, originZ;
    public final int sizeX, sizeY, sizeZ;
    private final double[][] breaks; // per axis, local coordinates from 0 to size
    private final int[][] breakBlock; // per axis and cell slab: the block coordinate it lies in
    public final int nx, ny, nz;
    private final int[] cellBlock;    // block index for cuttable cells, CELL_EMPTY or CELL_OBSTACLE
    private final BlockSample[] blocks;
    private final BlockSource source;
    private final BlockSample[] outside; // lazily sampled neighbours just outside the region, per face slot

    private StructureGrid(BlockSource source, int ox, int oy, int oz, int sx, int sy, int sz, BlockSample[] blocks, double[][] breaks) {
        this.source = source;
        this.originX = ox; this.originY = oy; this.originZ = oz;
        this.sizeX = sx; this.sizeY = sy; this.sizeZ = sz;
        this.blocks = blocks;
        this.breaks = breaks;
        this.nx = breaks[0].length - 1; this.ny = breaks[1].length - 1; this.nz = breaks[2].length - 1;
        this.breakBlock = new int[3][];
        for (int a = 0; a < 3; a++) {
            int n = breaks[a].length - 1;
            breakBlock[a] = new int[n];
            for (int i = 0; i < n; i++) breakBlock[a][i] = (int) Math.floor((breaks[a][i] + breaks[a][i + 1]) / 2);
        }
        this.cellBlock = new int[nx * ny * nz];
        this.outside = new BlockSample[2 * (sx * sy + sy * sz + sx * sz)];
        fillCells();
    }

    /**
     * Samples the region {@code [min, max)} (block coordinates) and builds its grid.
     *
     * @return the grid, or null if it would have more than {@code maxCells} cells
     */
    public static StructureGrid build(BlockSource source, int minX, int minY, int minZ, int maxX, int maxY, int maxZ, int maxCells) {
        int sx = maxX - minX, sy = maxY - minY, sz = maxZ - minZ;
        if (sx <= 0 || sy <= 0 || sz <= 0) throw new IllegalArgumentException("empty region");
        BlockSample[] blocks = new BlockSample[sx * sy * sz];
        double[][] raw = new double[3][];
        int[] rawCount = new int[3];
        for (int a = 0; a < 3; a++) {
            int size = a == 0 ? sx : a == 1 ? sy : sz;
            raw[a] = new double[size + 1 + 16];
            for (int i = 0; i <= size; i++) raw[a][rawCount[a]++] = i;
        }
        for (int z = 0; z < sz; z++) for (int y = 0; y < sy; y++) for (int x = 0; x < sx; x++) {
            BlockSample s = source.sample(minX + x, minY + y, minZ + z);
            if (s == null) s = BlockSample.SOLID_OBSTACLE;
            blocks[x + sx * (y + sy * z)] = s;
            if (!s.isCuttable() || s.boxes() == BlockSample.FULL_CUBE) continue;
            for (Aabb b : s.boxes()) {
                rawCount[0] = add(raw, rawCount, 0, x + clamp01(b.minX()), x + clamp01(b.maxX()));
                rawCount[1] = add(raw, rawCount, 1, y + clamp01(b.minY()), y + clamp01(b.maxY()));
                rawCount[2] = add(raw, rawCount, 2, z + clamp01(b.minZ()), z + clamp01(b.maxZ()));
            }
        }
        double[][] breaks = new double[3][];
        long cells = 1;
        for (int a = 0; a < 3; a++) {
            breaks[a] = dedupe(Arrays.copyOf(raw[a], rawCount[a]));
            cells *= breaks[a].length - 1;
        }
        if (cells > maxCells) return null;
        return new StructureGrid(source, minX, minY, minZ, sx, sy, sz, blocks, breaks);
    }

    private static double clamp01(double v) { return Math.max(0, Math.min(1, v)); }

    private static int add(double[][] raw, int[] count, int axis, double lo, double hi) {
        int n = count[axis];
        if (n + 2 > raw[axis].length) raw[axis] = Arrays.copyOf(raw[axis], raw[axis].length * 2);
        raw[axis][n] = lo;
        raw[axis][n + 1] = hi;
        return n + 2;
    }

    private static double[] dedupe(double[] v) {
        Arrays.sort(v);
        double[] out = new double[v.length];
        int n = 0;
        for (double d : v) {
            if (n > 0 && d - out[n - 1] < BREAK_EPSILON) {
                // Keep integers exact: a block boundary wins over a nearly equal box boundary.
                if (d == Math.rint(d)) out[n - 1] = d;
                continue;
            }
            out[n++] = d;
        }
        return Arrays.copyOf(out, n);
    }

    private void fillCells() {
        for (int k = 0; k < nz; k++) for (int j = 0; j < ny; j++) for (int i = 0; i < nx; i++) {
            int bx = breakBlock[0][i], by = breakBlock[1][j], bz = breakBlock[2][k];
            int b = blockIndex(bx, by, bz);
            BlockSample s = blocks[b];
            int value;
            if (s.isEmpty()) value = CELL_EMPTY;
            else if (!s.isCuttable()) value = CELL_OBSTACLE; // the whole block space anchors and blocks
            else {
                double cx = (breaks[0][i] + breaks[0][i + 1]) / 2 - bx;
                double cy = (breaks[1][j] + breaks[1][j + 1]) / 2 - by;
                double cz = (breaks[2][k] + breaks[2][k + 1]) / 2 - bz;
                value = CELL_EMPTY;
                for (Aabb box : s.boxes()) {
                    if (cx > box.minX() && cx < box.maxX() && cy > box.minY() && cy < box.maxY() && cz > box.minZ() && cz < box.maxZ()) {
                        value = b;
                        break;
                    }
                }
            }
            cellBlock[cellIndex(i, j, k)] = value;
        }
    }

    // ------------------------------------------------------------------ indexing

    public int cellCount() { return cellBlock.length; }
    public int cellIndex(int i, int j, int k) { return i + nx * (j + ny * k); }
    public int cellI(int cell) { return cell % nx; }
    public int cellJ(int cell) { return (cell / nx) % ny; }
    public int cellK(int cell) { return cell / (nx * ny); }

    public int blockCount() { return blocks.length; }
    public int blockIndex(int bx, int by, int bz) { return bx + sizeX * (by + sizeY * bz); }
    public int blockX(int block) { return block % sizeX; }
    public int blockY(int block) { return (block / sizeX) % sizeY; }
    public int blockZ(int block) { return block / (sizeX * sizeY); }
    public BlockSample block(int block) { return blocks[block]; }

    /** The cuttable block filling a cell, or {@link #CELL_EMPTY} / {@link #CELL_OBSTACLE}. */
    public int cellBlock(int cell) { return cellBlock[cell]; }
    public boolean isFilled(int cell) { return cellBlock[cell] >= 0; }
    public int cellMaterial(int cell) { return blocks[cellBlock[cell]].material(); }

    /** Breakpoint {@code index} along {@code axis} (local coordinates). */
    public double breakpoint(int axis, int index) { return breaks[axis][index]; }
    public int cells(int axis) { return breaks[axis].length - 1; }

    public double x(int i) { return breaks[0][i]; }
    public double y(int j) { return breaks[1][j]; }
    public double z(int k) { return breaks[2][k]; }

    /** The cell across face {@code dir} (SurfaceIds direction order), or -1 if outside the grid. */
    public int neighbour(int cell, int dir) {
        int i = cellI(cell), j = cellJ(cell), k = cellK(cell);
        switch (dir) {
            case 0 -> j--; case 1 -> j++; case 2 -> k--; case 3 -> k++; case 4 -> i--; default -> i++;
        }
        if (i < 0 || j < 0 || k < 0 || i >= nx || j >= ny || k >= nz) return -1;
        return cellIndex(i, j, k);
    }

    /**
     * Whether the space just outside the region across face {@code dir} of boundary cell {@code cell}
     * holds geometry (the structure continues beyond the region, or terrain or an obstacle is there).
     */
    public boolean outsideIsSolid(int cell, int dir) {
        int i = cellI(cell), j = cellJ(cell), k = cellK(cell);
        int bx = breakBlock[0][i], by = breakBlock[1][j], bz = breakBlock[2][k];
        int slot;
        int ox = bx, oy = by, oz = bz;
        switch (dir) {
            case 0 -> { oy = -1; slot = bx + sizeX * bz; }
            case 1 -> { oy = sizeY; slot = sizeX * sizeZ + bx + sizeX * bz; }
            case 2 -> { oz = -1; slot = 2 * sizeX * sizeZ + bx + sizeX * by; }
            case 3 -> { oz = sizeZ; slot = 2 * sizeX * sizeZ + sizeX * sizeY + bx + sizeX * by; }
            case 4 -> { ox = -1; slot = 2 * sizeX * sizeZ + 2 * sizeX * sizeY + by + sizeY * bz; }
            default -> { ox = sizeX; slot = 2 * sizeX * sizeZ + 2 * sizeX * sizeY + sizeY * sizeZ + by + sizeY * bz; }
        }
        BlockSample s = outside[slot];
        if (s == null) {
            s = source.sample(originX + ox, originY + oy, originZ + oz);
            if (s == null) s = BlockSample.SOLID_OBSTACLE;
            outside[slot] = s;
        }
        return !s.isEmpty();
    }

    /**
     * A block source that answers from this grid's samples inside the region and from the original
     * source outside it, so visibility rays never sample a block twice.
     */
    public BlockSource cachedSource() {
        return (x, y, z) -> {
            int lx = x - originX, ly = y - originY, lz = z - originZ;
            if (lx >= 0 && ly >= 0 && lz >= 0 && lx < sizeX && ly < sizeY && lz < sizeZ) return blocks[blockIndex(lx, ly, lz)];
            return source.sample(x, y, z);
        };
    }
}
