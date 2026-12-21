package dev.physicssaber.server;

import dev.physicssaber.core.collision.Aabb;
import dev.physicssaber.core.collision.StaticWorld;
import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.AABB;
import net.minecraft.world.phys.shapes.VoxelShape;

import java.util.List;

/**
 * Adapts a Minecraft level to the physics core: block collision shapes (unions of boxes) become
 * static {@link Aabb}s. Unloaded positions are reported as solid so fragments never fall into
 * chunks that are not there.
 */
final class LevelStaticWorld implements StaticWorld {
    private static final int MAX_SPAN = 48; // guard against pathological query regions

    private final ServerLevel level;
    private final BlockPos.MutableBlockPos cursor = new BlockPos.MutableBlockPos();

    LevelStaticWorld(ServerLevel level) {
        this.level = level;
    }

    @Override
    public void collectBoxes(Aabb r, List<Aabb> out) {
        int x0 = (int) Math.floor(r.minX()), y0 = (int) Math.floor(r.minY()), z0 = (int) Math.floor(r.minZ());
        int x1 = Math.min((int) Math.floor(r.maxX()), x0 + MAX_SPAN);
        int y1 = Math.min((int) Math.floor(r.maxY()), y0 + MAX_SPAN);
        int z1 = Math.min((int) Math.floor(r.maxZ()), z0 + MAX_SPAN);
        y0 = Math.max(y0, level.getMinBuildHeight());
        y1 = Math.min(y1, level.getMaxBuildHeight() - 1);
        for (int x = x0; x <= x1; x++) {
            for (int z = z0; z <= z1; z++) {
                for (int y = y0; y <= y1; y++) {
                    cursor.set(x, y, z);
                    if (!level.isLoaded(cursor)) {
                        out.add(new Aabb(x, y, z, x + 1, y + 1, z + 1));
                        continue;
                    }
                    BlockState state = level.getBlockState(cursor);
                    if (state.isAir()) continue;
                    VoxelShape shape = state.getCollisionShape(level, cursor);
                    if (shape.isEmpty()) continue;
                    for (AABB box : shape.toAabbs()) {
                        out.add(new Aabb(x + box.minX, y + box.minY, z + box.minZ, x + box.maxX, y + box.maxY, z + box.maxZ));
                    }
                }
            }
        }
    }
}
