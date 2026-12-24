package dev.physicssaber.core.structure;

import dev.physicssaber.core.blade.BladeSwing;
import dev.physicssaber.core.geometry.TriMesh;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.core.visibility.RaySolids;
import dev.physicssaber.core.visibility.Visibility;

import java.util.ArrayList;
import java.util.List;

/**
 * One blade swing against the world's structures, end to end and independent of Minecraft:
 * <ol>
 *   <li>a bounded region around the swing is sampled into a {@link StructureGrid} (unified geometry);</li>
 *   <li>the swing plane cuts it ({@link StructureCut}), splitting only cells the blade is exposed to
 *       ({@link Visibility}, against the real block boxes plus any extra solids such as fragments);</li>
 *   <li>each free piece and each static remainder is meshed ({@link StructureMesher}).</li>
 * </ol>
 * The caller applies the result: remove {@link Result#removedBlocks()}, spawn a rigid body for each
 * free piece and an immovable fragment for each static piece.
 */
public final class StructureSlicer {
    private StructureSlicer() {}

    /**
     * @param cutDepth      how deep below the visible surface the blade cuts (1 = the front block layer)
     * @param margin        blocks of context beyond the blade's reach on every side
     * @param maxCells      grid size limit; a region needing more cells is not cut
     * @param maxFreeBlocks a loose piece with more blocks than this stays in place
     */
    public record Settings(double cutDepth, int margin, int maxCells, int maxFreeBlocks) {}

    /**
     * A piece in world space: its mesh is in grid-local coordinates, offset by {@code origin}.
     *
     * @param palette         material ids (source ids) indexed by the palette index in each triangle's surface
     * @param materialVolumes volume (cubic blocks) of each palette material inside the piece; sums to its volume
     * @param blocks          world block positions it was made from, as {x, y, z} triples
     */
    public record Piece(TriMesh mesh, int[] palette, double[] materialVolumes, Vector3 origin, int[] blocks) {
        public int blockCount() { return blocks.length / 3; }
    }

    public enum Status { OK, REGION_TOO_COMPLEX }

    /**
     * @param removedBlocks world positions of blocks to remove, as {x, y, z} triples
     */
    public record Result(Status status, StructureCut cut, List<Piece> free, List<Piece> statics, int[] removedBlocks) {
        public StructureCut.Outcome outcome() { return cut == null ? StructureCut.Outcome.MISSED : cut.outcome(); }
    }

    public static Result slice(BlockSource source, BladeSwing swing, Settings settings, RaySolids extraSolids, int cutSerial) {
        Vector3 eye = swing.eye();
        double r = swing.reach() + settings.margin();
        StructureGrid grid = StructureGrid.build(source,
                (int) Math.floor(eye.x() - r), (int) Math.floor(eye.y() - r), (int) Math.floor(eye.z() - r),
                (int) Math.ceil(eye.x() + r), (int) Math.ceil(eye.y() + r), (int) Math.ceil(eye.z() + r), settings.maxCells());
        if (grid == null) return new Result(Status.REGION_TOO_COMPLEX, null, List.of(), List.of(), new int[0]);
        RaySolids blocks = new BlockSourceRaySolids(grid.cachedSource());
        RaySolids solids = extraSolids == null ? blocks : (o, d, maxT, out) -> {
            blocks.collect(o, d, maxT, out);
            extraSolids.collect(o, d, maxT, out);
        };
        StructureCut.Eligibility exposed = p -> swing.inFan(p, 1e-2)
                && Visibility.reachable(solids, eye, p, swing.reach(), settings.cutDepth());
        StructureCut cut = StructureCut.compute(grid, swing.plane(), exposed, settings.maxFreeBlocks());
        return finish(grid, cut, cutSerial);
    }

    /** Meshes the pieces of a computed cut. */
    public static Result finish(StructureGrid grid, StructureCut cut, int cutSerial) {
        Vector3 origin = new Vector3(grid.originX, grid.originY, grid.originZ);
        List<Piece> free = new ArrayList<>(), statics = new ArrayList<>();
        for (StructureCut.Piece p : cut.freePieces()) free.add(piece(grid, cut, p, origin, cutSerial));
        for (StructureCut.Piece p : cut.staticPieces()) statics.add(piece(grid, cut, p, origin, cutSerial));
        return new Result(Status.OK, cut, free, statics, worldBlocks(grid, cut.removedBlocks()));
    }

    private static Piece piece(StructureGrid grid, StructureCut cut, StructureCut.Piece p, Vector3 origin, int cutSerial) {
        MaterialPalette palette = new MaterialPalette();
        TriMesh mesh = StructureMesher.mesh(cut, p.parts(), cutSerial, palette);
        return new Piece(mesh, palette.materials(), materialVolumes(cut, p.parts(), palette), origin, worldBlocks(grid, p.blocks()));
    }

    /**
     * Exact volume of each material in a set of parts: a whole cell is its box; a half cell is measured
     * from its own closed mesh (the cell clipped by the plane).
     */
    static double[] materialVolumes(StructureCut cut, int[] parts, MaterialPalette palette) {
        StructureGrid g = cut.grid();
        double[] out = new double[palette.size()];
        for (int p : parts) {
            int c = StructureCut.partCell(p);
            int m = palette.indexOf(g.cellMaterial(c));
            if (m >= out.length) out = java.util.Arrays.copyOf(out, m + 1);
            if (cut.isSplit(c)) {
                out[m] += dev.physicssaber.core.geometry.MassProperties.of(StructureMesher.mesh(cut, new int[]{p}, 0, new MaterialPalette())).volume();
            } else {
                int i = g.cellI(c), j = g.cellJ(c), k = g.cellK(c);
                out[m] += (g.x(i + 1) - g.x(i)) * (g.y(j + 1) - g.y(j)) * (g.z(k + 1) - g.z(k));
            }
        }
        return out;
    }

    private static int[] worldBlocks(StructureGrid grid, int[] blocks) {
        int[] out = new int[blocks.length * 3];
        for (int i = 0; i < blocks.length; i++) {
            out[i * 3] = grid.originX + grid.blockX(blocks[i]);
            out[i * 3 + 1] = grid.originY + grid.blockY(blocks[i]);
            out[i * 3 + 2] = grid.originZ + grid.blockZ(blocks[i]);
        }
        return out;
    }
}
