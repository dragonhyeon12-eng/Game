package dev.physicssaber.server.structure;

import dev.physicssaber.core.collision.Aabb;
import dev.physicssaber.core.structure.BlockSample;
import dev.physicssaber.core.structure.BlockSource;
import dev.physicssaber.entity.FragmentEntity;
import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.level.block.Block;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.AABB;

import java.util.ArrayList;
import java.util.Collection;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/**
 * The live level as a {@link BlockSource} for structure cutting:
 * <ul>
 *   <li>every block is classified by {@link BlockClassifier}, which decides what is cut, what blocks the
 *       blade and anchors, and what is passed through; its outline boxes are the geometry, and the material
 *       id is the block state id (so fragments keep the exact state and its textures);</li>
 *   <li>unloaded positions are immovable obstacles: a cut never frees anything held by an unloaded chunk;</li>
 *   <li>positions taken by anchored stubs (static fragments) are obstacles without boxes: they anchor
 *       what touches them, and the stub's real mesh occludes the blade (as a fragment solid).</li>
 * </ul>
 */
public final class LevelBlockSource implements BlockSource {
    private static final BlockSample STUB = BlockSample.obstacle(List.of());
    /** Samples of blocks whose shape depends only on their state. */
    private static final Map<BlockState, BlockSample> CACHE = new ConcurrentHashMap<>();

    private final ServerLevel level;
    private final Set<Long> stubs = new HashSet<>();
    private final BlockPos.MutableBlockPos pos = new BlockPos.MutableBlockPos();

    public LevelBlockSource(ServerLevel level, Collection<FragmentEntity> fragments) {
        this.level = level;
        for (FragmentEntity f : fragments) {
            if (!f.isStatic() || f.isRemoved()) continue;
            for (long p : f.occupiedBlocks()) stubs.add(p);
        }
    }

    @Override
    public BlockSample sample(int x, int y, int z) {
        pos.set(x, y, z);
        if (stubs.contains(pos.asLong())) return STUB;
        if (!level.isLoaded(pos)) return BlockSample.SOLID_OBSTACLE;
        BlockState state = level.getBlockState(pos);
        if (state.isAir()) return BlockSample.EMPTY;
        BlockSample cached = CACHE.get(state);
        if (cached != null) return cached;
        BlockClassifier.Result r = BlockClassifier.classify(level, pos, state);
        BlockSample s = switch (r.kind()) {
            case EMPTY -> BlockSample.EMPTY;
            case CUTTABLE -> BlockSample.cuttable(Block.getId(state), boxes(r.boxes()));
            case OBSTACLE -> BlockSample.obstacle(boxes(r.boxes()));
        };
        if (!state.getBlock().hasDynamicShape() && !state.hasOffsetFunction()) CACHE.put(state, s);
        return s;
    }

    private static List<Aabb> boxes(List<AABB> in) {
        List<Aabb> out = new ArrayList<>(in.size());
        for (AABB b : in) out.add(new Aabb(b.minX, b.minY, b.minZ, b.maxX, b.maxY, b.maxZ));
        return out;
    }
}
