package dev.physicssaber.server.structure;

import net.minecraft.core.BlockPos;
import net.minecraft.tags.BlockTags;
import net.minecraft.world.level.BlockGetter;
import net.minecraft.world.level.block.Block;
import net.minecraft.world.level.block.LiquidBlock;
import net.minecraft.world.level.block.RedStoneWireBlock;
import net.minecraft.world.level.block.RenderShape;
import net.minecraft.world.level.block.piston.MovingPistonBlock;
import net.minecraft.world.level.block.piston.PistonBaseBlock;
import net.minecraft.world.level.block.piston.PistonHeadBlock;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.AABB;
import net.minecraft.world.phys.shapes.VoxelShape;

import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Decides, for each block, whether the blade cuts it, passes through it or is stopped by it. Every block
 * gets an explicit class with a reason, and nothing unsupported is treated as a plain cube. See
 * docs/ARCHITECTURE_AUDIT.md section 3.5 for the policy.
 */
public final class BlockClassifier {
    /** Blocks built from more boxes than this are not cut (their sub-grid would explode). */
    public static final int MAX_BOXES = 16;

    public enum Kind {
        /** No solid geometry: the blade passes through, and the block neither occludes nor anchors. */
        EMPTY,
        /** Solid, cuttable geometry, given by its outline boxes. */
        CUTTABLE,
        /** Solid but not cuttable: it stops the blade, occludes and anchors. */
        OBSTACLE
    }

    public enum Reason {
        AIR, FLUID, NON_SOLID, SOLID, LEAVES, UNLOADED, UNBREAKABLE, BLOCK_ENTITY, REDSTONE, WATERLOGGED,
        NON_MODEL_RENDER, DYNAMIC_SHAPE, NO_OUTLINE, COMPLEX_SHAPE
    }

    /** @param boxes block-local boxes (outline shape) for CUTTABLE and OBSTACLE blocks; empty for EMPTY */
    public record Result(Kind kind, Reason reason, List<AABB> boxes) {}

    private static final Result AIR = new Result(Kind.EMPTY, Reason.AIR, List.of());
    private static final Result UNLOADED = new Result(Kind.OBSTACLE, Reason.UNLOADED, List.of(new AABB(0, 0, 0, 1, 1, 1)));
    /** Shapes that depend only on the block state are cached per state. */
    private static final Map<BlockState, Result> CACHE = new ConcurrentHashMap<>();

    private BlockClassifier() {}

    public static Result unloaded() { return UNLOADED; }

    public static Result classify(BlockGetter level, BlockPos pos, BlockState state) {
        if (state.isAir()) return AIR;
        Result cached = CACHE.get(state);
        if (cached != null) return cached;
        Result r = compute(level, pos, state);
        if (!state.getBlock().hasDynamicShape() && !state.hasOffsetFunction()) CACHE.put(state, r);
        return r;
    }

    private static Result compute(BlockGetter level, BlockPos pos, BlockState state) {
        Block block = state.getBlock();
        if (!state.getFluidState().isEmpty()) {
            if (block instanceof LiquidBlock) return new Result(Kind.EMPTY, Reason.FLUID, List.of());
            return obstacle(Reason.WATERLOGGED, state, level, pos);
        }
        VoxelShape collision = state.getCollisionShape(level, pos);
        if (collision.isEmpty()) return new Result(Kind.EMPTY, Reason.NON_SOLID, List.of());
        if (state.getDestroySpeed(level, pos) < 0) return obstacle(Reason.UNBREAKABLE, state, level, pos);
        if (state.hasBlockEntity()) return obstacle(Reason.BLOCK_ENTITY, state, level, pos);
        if (state.isSignalSource() || block instanceof RedStoneWireBlock || block instanceof PistonBaseBlock
                || block instanceof PistonHeadBlock || block instanceof MovingPistonBlock) {
            return obstacle(Reason.REDSTONE, state, level, pos);
        }
        if (state.getRenderShape() != RenderShape.MODEL) return obstacle(Reason.NON_MODEL_RENDER, state, level, pos);
        if (block.hasDynamicShape() || state.hasOffsetFunction()) return obstacle(Reason.DYNAMIC_SHAPE, state, level, pos);
        VoxelShape outline = state.getShape(level, pos);
        if (outline.isEmpty()) return new Result(Kind.OBSTACLE, Reason.NO_OUTLINE, collision.toAabbs());
        List<AABB> boxes = outline.toAabbs();
        if (boxes.size() > MAX_BOXES) return new Result(Kind.OBSTACLE, Reason.COMPLEX_SHAPE, boxes);
        return new Result(Kind.CUTTABLE, state.is(BlockTags.LEAVES) ? Reason.LEAVES : Reason.SOLID, boxes);
    }

    private static Result obstacle(Reason reason, BlockState state, BlockGetter level, BlockPos pos) {
        VoxelShape s = state.getShape(level, pos);
        if (s.isEmpty()) s = state.getCollisionShape(level, pos);
        return new Result(Kind.OBSTACLE, reason, s.toAabbs());
    }
}
