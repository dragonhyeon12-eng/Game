package dev.physicssaber.core.structure;

import dev.physicssaber.core.geometry.Plane;
import dev.physicssaber.core.math.Vector3;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.BitSet;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * One arbitrary-angle plane cut through the unified geometry of a {@link StructureGrid}.
 * <p>
 * The plane splits every grid cell it crosses that the blade can reach ({@link Eligibility}) into two
 * convex halves; reachable faces lying exactly in the plane are separated. Cells the plane crosses but
 * the blade cannot reach (hidden behind other geometry, too deep, out of reach) stay whole, so the cut
 * can end inside the structure as a partial slit. A <b>part</b> is a whole cell or one half of a split
 * cell; parts are joined across shared faces on the same side of the plane, never across the plane, and
 * the connected sets that result are the structure's pieces after the cut.
 * <p>
 * A piece is <b>anchored</b> if it touches geometry it cannot take with it: an obstacle block, or solid
 * space beyond the region (the structure or the terrain continues). A piece is <b>free</b>, and
 * becomes a rigid body, if it is not anchored and the cut actually separated it: either it was
 * anchored before the cut, or the cut split its formerly connected structure into several pieces. A
 * slit in a floating structure therefore does not make it fall.
 * <p>
 * World edit plan: every block with any part in a free piece is removed; parts of removed blocks that
 * stay anchored become static pieces (the slanted stub of a block left behind), one per block and
 * connected set. All other blocks are left exactly as they are.
 */
public final class StructureCut {
    /** Plane distances smaller than this are on the plane. Larger than the breakpoint tolerance, so
     *  intersection points never come closer than this to a grid vertex. */
    public static final double PLANE_EPSILON = 1e-6;

    /** Decides whether the blade reaches a point (world coordinates) on the cut. */
    @FunctionalInterface
    public interface Eligibility {
        boolean eligible(Vector3 worldPoint);
    }

    public enum Outcome {
        /** The plane does not pass through any cuttable geometry in the region. */
        MISSED,
        /** The plane crosses geometry, but none of it is exposed to the blade. */
        NOT_EXPOSED,
        /** Exposed geometry was cut, but nothing came loose (a slit or a scar only). */
        NO_SEPARATION,
        /** At least one piece came loose. */
        SEPARATED
    }

    /**
     * A piece of the structure after the cut.
     *
     * @param parts  its parts, sorted (see {@link #partCell}, {@link #isNegativeHalf})
     * @param blocks grid block indices it occupies, sorted
     */
    public record Piece(int[] parts, int[] blocks) {
        public int blockCount() { return blocks.length; }
    }

    private final StructureGrid grid;
    private final Plane worldPlane;
    private final Vector3 n;
    private final double off;
    private final double[] dx, dy, dz;
    private final BitSet split = new BitSet();
    private final BitSet crossed = new BitSet();
    private final Set<Long> separatedFaces = new HashSet<>(); // cell * 6 + dir, both sides recorded
    private int[] parent;
    private final List<Piece> freePieces = new ArrayList<>();
    private final List<Piece> staticPieces = new ArrayList<>();
    private int[] removedBlocks = new int[0];
    private int crossedCells, splitCells, anchoredPieces, oversizedPieces;
    private Outcome outcome;

    private StructureCut(StructureGrid grid, Plane worldPlane) {
        this.grid = grid;
        this.worldPlane = worldPlane;
        this.n = worldPlane.normal();
        this.off = worldPlane.offset() - n.dot(new Vector3(grid.originX, grid.originY, grid.originZ));
        dx = new double[grid.nx + 1];
        dy = new double[grid.ny + 1];
        dz = new double[grid.nz + 1];
        for (int i = 0; i <= grid.nx; i++) dx[i] = n.x() * grid.x(i);
        for (int j = 0; j <= grid.ny; j++) dy[j] = n.y() * grid.y(j);
        for (int k = 0; k <= grid.nz; k++) dz[k] = n.z() * grid.z(k);
    }

    /**
     * Cuts the structure.
     *
     * @param maxFreeBlocks a loose piece with more blocks than this stays in place (reported as oversized)
     */
    public static StructureCut compute(StructureGrid grid, Plane worldPlane, Eligibility eligibility, int maxFreeBlocks) {
        StructureCut c = new StructureCut(grid, worldPlane);
        c.run(eligibility, maxFreeBlocks);
        return c;
    }

    // ------------------------------------------------------------------ plane geometry (local coordinates)

    /** Signed distance of grid vertex (i, j, k) to the plane, snapped to exactly 0 near the plane. */
    public double d(int i, int j, int k) {
        double v = dx[i] + dy[j] + dz[k] - off;
        return Math.abs(v) < PLANE_EPSILON ? 0 : v;
    }

    public Vector3 normal() { return n; }
    public Plane worldPlane() { return worldPlane; }
    public StructureGrid grid() { return grid; }

    /**
     * Where the plane crosses the grid edge between vertices (i, j, k) and the next vertex along
     * {@code axis}. Always computed from the lower endpoint, so every face sharing the edge gets the
     * bit-identical point.
     */
    public Vector3 crossing(int i, int j, int k, int axis) {
        int i2 = i + (axis == 0 ? 1 : 0), j2 = j + (axis == 1 ? 1 : 0), k2 = k + (axis == 2 ? 1 : 0);
        double da = d(i, j, k), db = d(i2, j2, k2);
        double t = da / (da - db);
        double ax = grid.x(i), ay = grid.y(j), az = grid.z(k);
        return new Vector3(ax + (grid.x(i2) - ax) * t, ay + (grid.y(j2) - ay) * t, az + (grid.z(k2) - az) * t);
    }

    /** Face corner offsets (i, j, k) per direction, counter-clockwise seen from outside. */
    static final int[][][] FACE_CORNERS = {
            {{0, 0, 0}, {1, 0, 0}, {1, 0, 1}, {0, 0, 1}}, // DOWN
            {{0, 1, 0}, {0, 1, 1}, {1, 1, 1}, {1, 1, 0}}, // UP
            {{0, 0, 0}, {0, 1, 0}, {1, 1, 0}, {1, 0, 0}}, // NORTH
            {{0, 0, 1}, {1, 0, 1}, {1, 1, 1}, {0, 1, 1}}, // SOUTH
            {{0, 0, 0}, {0, 0, 1}, {0, 1, 1}, {0, 1, 0}}, // WEST
            {{1, 0, 0}, {1, 1, 0}, {1, 1, 1}, {1, 0, 1}}, // EAST
    };

    /** -1, 0 (coplanar), +1 for a face entirely on one side; 2 if the plane crosses it. */
    public int faceSide(int cell, int dir) {
        int i = grid.cellI(cell), j = grid.cellJ(cell), k = grid.cellK(cell);
        boolean pos = false, neg = false;
        for (int[] c : FACE_CORNERS[dir]) {
            double v = d(i + c[0], j + c[1], k + c[2]);
            if (v > 0) pos = true; else if (v < 0) neg = true;
        }
        return pos && neg ? 2 : pos ? 1 : neg ? -1 : 0;
    }

    /** -1 or +1 for a cell entirely on one side (touching allowed); 2 if the plane crosses it. */
    public int cellSide(int cell) {
        int i = grid.cellI(cell), j = grid.cellJ(cell), k = grid.cellK(cell);
        boolean pos = false, neg = false;
        for (int c = 0; c < 8; c++) {
            double v = d(i + (c & 1), j + ((c >> 1) & 1), k + ((c >> 2) & 1));
            if (v > 0) pos = true; else if (v < 0) neg = true;
        }
        return pos && neg ? 2 : pos ? 1 : -1;
    }

    /**
     * The cross-section of a cell with the plane: a convex polygon, ordered counter-clockwise around
     * the plane normal. Empty if the plane does not cross the cell.
     */
    public List<Vector3> section(int cell) {
        int i = grid.cellI(cell), j = grid.cellJ(cell), k = grid.cellK(cell);
        List<Vector3> pts = new ArrayList<>(6);
        for (int c = 0; c < 8; c++) {
            int ci = i + (c & 1), cj = j + ((c >> 1) & 1), ck = k + ((c >> 2) & 1);
            if (d(ci, cj, ck) == 0) pts.add(new Vector3(grid.x(ci), grid.y(cj), grid.z(ck)));
        }
        for (int axis = 0; axis < 3; axis++) {
            for (int a = 0; a < 2; a++) for (int b = 0; b < 2; b++) {
                int ci = i, cj = j, ck = k;
                if (axis == 0) { cj += a; ck += b; } else if (axis == 1) { ci += a; ck += b; } else { ci += a; cj += b; }
                double d0 = d(ci, cj, ck);
                double d1 = d(ci + (axis == 0 ? 1 : 0), cj + (axis == 1 ? 1 : 0), ck + (axis == 2 ? 1 : 0));
                if ((d0 > 0 && d1 < 0) || (d0 < 0 && d1 > 0)) pts.add(crossing(ci, cj, ck, axis));
            }
        }
        if (pts.size() < 3) return List.of();
        Vector3 centre = Vector3.ZERO;
        for (Vector3 p : pts) centre = centre.add(p);
        Vector3 c = centre.scale(1.0 / pts.size());
        Vector3 u = n.anyPerpendicular(), v = n.cross(u);
        pts.sort((p, q) -> Double.compare(Math.atan2(p.sub(c).dot(v), p.sub(c).dot(u)), Math.atan2(q.sub(c).dot(v), q.sub(c).dot(u))));
        return pts;
    }

    // ------------------------------------------------------------------ parts

    public boolean isSplit(int cell) { return split.get(cell); }
    public boolean isCrossed(int cell) { return crossed.get(cell); }
    public static int partCell(int part) { return part >> 1; }
    public static boolean isNegativeHalf(int part) { return (part & 1) != 0; }

    /** The part of {@code cell} lying on {@code side} (+1 / -1) of the plane. */
    public int part(int cell, int side) { return split.get(cell) && side < 0 ? cell * 2 + 1 : cell * 2; }

    /** Which side of the plane a part occupies: +1, -1, or 0 for a whole cell crossed by the plane. */
    public int partSide(int part) {
        int cell = partCell(part);
        if (split.get(cell)) return isNegativeHalf(part) ? -1 : 1;
        int s = cellSide(cell);
        return s == 2 ? 0 : s;
    }

    /** Whether the face between {@code cell} and its neighbour across {@code dir} lies in the plane and was cut open. */
    public boolean isSeparatedFace(int cell, int dir) { return separatedFaces.contains(cell * 6L + dir); }

    // ------------------------------------------------------------------ the cut

    @FunctionalInterface
    private interface Link {
        void join(int a, int b);
    }

    private void run(Eligibility eligibility, int maxFreeBlocks) {
        int cells = grid.cellCount();
        Vector3 origin = new Vector3(grid.originX, grid.originY, grid.originZ);
        // 1. Crossed cells; split those the blade reaches.
        for (int c = 0; c < cells; c++) {
            if (!grid.isFilled(c) || cellSide(c) != 2) continue;
            crossed.set(c);
            crossedCells++;
            List<Vector3> s = section(c);
            if (s.isEmpty()) continue;
            Vector3 centre = Vector3.ZERO;
            for (Vector3 p : s) centre = centre.add(p);
            if (eligibility.eligible(centre.scale(1.0 / s.size()).add(origin))) {
                split.set(c);
                splitCells++;
            }
        }
        // 2. Faces lying in the plane between two filled cells: cut open if either side is reachable.
        boolean anyCoplanar = false;
        for (int c = 0; c < cells; c++) {
            if (!grid.isFilled(c) || crossed.get(c)) continue;
            for (int dir = 1; dir < 6; dir += 2) { // positive directions; each face once
                int q = grid.neighbour(c, dir);
                if (q < 0 || !grid.isFilled(q) || faceSide(c, dir) != 0) continue;
                anyCoplanar = true;
                if (eligibility.eligible(coplanarTestPoint(c, dir, true).add(origin))
                        || eligibility.eligible(coplanarTestPoint(c, dir, false).add(origin))) {
                    separatedFaces.add(c * 6L + dir);
                    separatedFaces.add(q * 6L + (dir ^ 1));
                }
            }
        }
        if (crossedCells == 0 && !anyCoplanar) { outcome = Outcome.MISSED; return; }
        if (splitCells == 0 && separatedFaces.isEmpty()) { outcome = Outcome.NOT_EXPOSED; return; }

        // 3. Pieces after the cut (post) and connectivity before it (pre).
        parent = new int[cells * 2];
        int[] pre = new int[cells * 2];
        for (int p = 0; p < parent.length; p++) { parent[p] = p; pre[p] = p; }
        BitSet anchoredPart = new BitSet();
        for (int c = 0; c < cells; c++) {
            if (!grid.isFilled(c)) continue;
            if (split.get(c)) union(pre, c * 2, c * 2 + 1);
            final int cell = c;
            links(c, (a, b) -> union(parent, a, b), true);
            links(c, (a, b) -> union(pre, a, b), false);
            for (int dir = 0; dir < 6; dir++) {
                int q = grid.neighbour(c, dir);
                boolean anchor = q < 0 ? grid.outsideIsSolid(c, dir) : grid.cellBlock(q) == StructureGrid.CELL_OBSTACLE;
                if (!anchor) continue;
                int fs = faceSide(cell, dir);
                if (fs == 2) { anchoredPart.set(part(cell, 1)); anchoredPart.set(part(cell, -1)); }
                else anchoredPart.set(part(cell, fs == 0 ? 1 : fs));
            }
        }

        // 4. Gather pieces.
        Map<Integer, List<Integer>> pieceParts = new HashMap<>();
        Map<Integer, Boolean> anchored = new HashMap<>();
        Map<Integer, Set<Integer>> preGroups = new HashMap<>(); // pre root -> post roots
        Set<Integer> preAnchored = new HashSet<>();
        for (int c = 0; c < cells; c++) {
            if (!grid.isFilled(c)) continue;
            for (int h = 0; h < (split.get(c) ? 2 : 1); h++) {
                int p = c * 2 + h;
                int r = find(parent, p);
                pieceParts.computeIfAbsent(r, x -> new ArrayList<>()).add(p);
                boolean a = anchoredPart.get(p);
                anchored.merge(r, a, Boolean::logicalOr);
                int pr = find(pre, p);
                preGroups.computeIfAbsent(pr, x -> new HashSet<>()).add(r);
                if (a) preAnchored.add(pr);
            }
        }
        Map<Integer, Integer> preOf = new HashMap<>();
        preGroups.forEach((pr, roots) -> roots.forEach(r -> preOf.put(r, pr)));

        BitSet freeParts = new BitSet();
        for (Map.Entry<Integer, List<Integer>> e : pieceParts.entrySet()) {
            int r = e.getKey();
            if (anchored.get(r)) continue;
            int pr = preOf.get(r);
            boolean separated = preAnchored.contains(pr) || preGroups.get(pr).size() >= 2;
            if (!separated) continue;
            Piece piece = piece(e.getValue());
            if (piece.blockCount() > maxFreeBlocks) { oversizedPieces++; continue; }
            freePieces.add(piece);
            for (int p : piece.parts()) freeParts.set(p);
        }
        anchoredPieces = (int) anchored.values().stream().filter(b -> b).count();
        if (freePieces.isEmpty()) { outcome = Outcome.NO_SEPARATION; return; }
        outcome = Outcome.SEPARATED;

        // 5. Removed blocks and their anchored remainders.
        BitSet removed = new BitSet();
        for (int p = freeParts.nextSetBit(0); p >= 0; p = freeParts.nextSetBit(p + 1)) removed.set(grid.cellBlock(partCell(p)));
        removedBlocks = removed.stream().toArray();
        BitSet stubParts = new BitSet();
        for (int c = 0; c < cells; c++) {
            if (!grid.isFilled(c) || !removed.get(grid.cellBlock(c))) continue;
            for (int h = 0; h < (split.get(c) ? 2 : 1); h++) if (!freeParts.get(c * 2 + h)) stubParts.set(c * 2 + h);
        }
        if (!stubParts.isEmpty()) {
            int[] stub = new int[cells * 2];
            for (int p = stubParts.nextSetBit(0); p >= 0; p = stubParts.nextSetBit(p + 1)) stub[p] = p;
            for (int p = stubParts.nextSetBit(0); p >= 0; p = stubParts.nextSetBit(p + 1)) {
                if (isNegativeHalf(p) && stubParts.get(p - 1)) continue; // links come from the cell's first part
                int c = partCell(p);
                links(c, (a, b) -> {
                    if (stubParts.get(a) && stubParts.get(b) && grid.cellBlock(partCell(a)) == grid.cellBlock(partCell(b))) union(stub, a, b);
                }, true);
            }
            Map<Integer, List<Integer>> groups = new HashMap<>();
            for (int p = stubParts.nextSetBit(0); p >= 0; p = stubParts.nextSetBit(p + 1)) groups.computeIfAbsent(find(stub, p), x -> new ArrayList<>()).add(p);
            for (List<Integer> g : groups.values()) staticPieces.add(piece(g));
            staticPieces.sort((a, b) -> Integer.compare(a.parts()[0], b.parts()[0]));
        }
        freePieces.sort((a, b) -> Integer.compare(b.parts().length, a.parts().length));
    }

    private Piece piece(List<Integer> parts) {
        int[] ps = parts.stream().mapToInt(Integer::intValue).sorted().toArray();
        int[] blocks = Arrays.stream(ps).map(p -> grid.cellBlock(partCell(p))).distinct().sorted().toArray();
        return new Piece(ps, blocks);
    }

    /**
     * Joins the parts of {@code c} to those of its neighbours in the positive directions (so each face
     * is visited once). With {@code afterCut}, nothing is joined across the plane: crossed faces join
     * same-side parts only, and faces lying in the plane that the cut opened are not joined at all.
     */
    private void links(int c, Link link, boolean afterCut) {
        for (int dir = 1; dir < 6; dir += 2) {
            int q = grid.neighbour(c, dir);
            if (q < 0 || !grid.isFilled(q)) continue;
            if (!afterCut) { link.join(c * 2, q * 2); continue; }
            int fs = faceSide(c, dir);
            if (fs == 2) {
                link.join(part(c, 1), part(q, 1));
                link.join(part(c, -1), part(q, -1));
            } else if (fs == 0) {
                if (!separatedFaces.contains(c * 6L + dir)) link.join(c * 2, q * 2);
            } else {
                link.join(part(c, fs), part(q, fs));
            }
        }
    }

    /** A point just inside {@code cell} (or its neighbour) at the centre of a face lying in the plane. */
    private Vector3 coplanarTestPoint(int cell, int dir, boolean ownSide) {
        int i = grid.cellI(cell), j = grid.cellJ(cell), k = grid.cellK(cell);
        double cx = (grid.x(i) + grid.x(i + 1)) / 2, cy = (grid.y(j) + grid.y(j + 1)) / 2, cz = (grid.z(k) + grid.z(k + 1)) / 2;
        int axis = dir == 0 || dir == 1 ? 1 : dir == 2 || dir == 3 ? 2 : 0;
        boolean positive = (dir & 1) == 1;
        int idx = axis == 0 ? i : axis == 1 ? j : k;
        double face = grid.breakpoint(axis, idx + (positive ? 1 : 0));
        double inward = 1e-3 * (positive ? -1 : 1) * (ownSide ? 1 : -1);
        if (axis == 0) cx = face + inward; else if (axis == 1) cy = face + inward; else cz = face + inward;
        return new Vector3(cx, cy, cz);
    }

    private static int find(int[] p, int x) {
        while (p[x] != x) { p[x] = p[p[x]]; x = p[x]; }
        return x;
    }

    private static void union(int[] p, int a, int b) {
        int ra = find(p, a), rb = find(p, b);
        if (ra != rb) p[Math.max(ra, rb)] = Math.min(ra, rb);
    }

    // ------------------------------------------------------------------ results

    public Outcome outcome() { return outcome; }
    /** Loose pieces, largest first: each becomes one rigid body. */
    public List<Piece> freePieces() { return List.copyOf(freePieces); }
    /** Anchored remainders of removed blocks: each becomes one immovable fragment. */
    public List<Piece> staticPieces() { return List.copyOf(staticPieces); }
    /** Grid block indices to remove from the world. */
    public int[] removedBlocks() { return removedBlocks.clone(); }
    public int crossedCells() { return crossedCells; }
    public int splitCells() { return splitCells; }
    public int separatedFaceCount() { return separatedFaces.size() / 2; }
    public int anchoredPieces() { return anchoredPieces; }
    /** Loose pieces left in place because they exceeded the size limit. */
    public int oversizedPieces() { return oversizedPieces; }
}
