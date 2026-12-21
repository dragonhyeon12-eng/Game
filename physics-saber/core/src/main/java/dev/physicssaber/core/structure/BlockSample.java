package dev.physicssaber.core.structure;

import dev.physicssaber.core.collision.Aabb;

import java.util.List;

/**
 * What one block position holds, as far as structure geometry is concerned.
 *
 * @param kind     how the cutter treats the block
 * @param material opaque material id (the Minecraft layer uses the block state id); meaningful for
 *                 {@link Kind#CUTTABLE}
 * @param boxes    the block's solid geometry as boxes in block-local coordinates (0..1); used for
 *                 cuttable blocks (geometry) and for obstacles (they still occlude the blade)
 */
public record BlockSample(Kind kind, int material, List<Aabb> boxes) {
    public enum Kind {
        /** Not geometry: air, fluids, plants. The blade passes through; it anchors nothing. */
        EMPTY,
        /** Solid geometry that the blade cuts and that can become part of a fragment. */
        CUTTABLE,
        /** Solid geometry the blade cannot cut: it stops the blade and anchors what touches it. */
        OBSTACLE
    }

    public static final List<Aabb> FULL_CUBE = List.of(new Aabb(0, 0, 0, 1, 1, 1));
    public static final BlockSample EMPTY = new BlockSample(Kind.EMPTY, 0, List.of());
    /** Unknown or unloaded space: treated as an immovable full cube. */
    public static final BlockSample SOLID_OBSTACLE = new BlockSample(Kind.OBSTACLE, 0, FULL_CUBE);

    public BlockSample {
        boxes = List.copyOf(boxes);
        if (kind == Kind.CUTTABLE && boxes.isEmpty()) throw new IllegalArgumentException("cuttable block without geometry");
    }

    public static BlockSample cube(int material) {
        return new BlockSample(Kind.CUTTABLE, material, FULL_CUBE);
    }

    public static BlockSample cuttable(int material, List<Aabb> boxes) {
        return new BlockSample(Kind.CUTTABLE, material, boxes);
    }

    public static BlockSample obstacle(List<Aabb> boxes) {
        return new BlockSample(Kind.OBSTACLE, 0, boxes);
    }

    public boolean isEmpty() { return kind == Kind.EMPTY; }
    public boolean isCuttable() { return kind == Kind.CUTTABLE; }
}
