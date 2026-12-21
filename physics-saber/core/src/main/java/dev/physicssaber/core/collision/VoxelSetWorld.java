package dev.physicssaber.core.collision;

import java.util.HashSet;
import java.util.List;
import java.util.Set;

/** A {@link StaticWorld} made of full unit blocks; used by the standalone lab and tests. */
public final class VoxelSetWorld implements StaticWorld {
    private final Set<Long> solid = new HashSet<>();

    public VoxelSetWorld fill(int x0, int y0, int z0, int x1, int y1, int z1) {
        for (int x = x0; x <= x1; x++) for (int y = y0; y <= y1; y++) for (int z = z0; z <= z1; z++) solid.add(key(x, y, z));
        return this;
    }

    public VoxelSetWorld remove(int x, int y, int z) {
        solid.remove(key(x, y, z));
        return this;
    }

    public boolean isSolid(int x, int y, int z) { return solid.contains(key(x, y, z)); }

    private static long key(int x, int y, int z) {
        return ((long) x & 0xFFFFF) << 40 | ((long) y & 0xFFFFF) << 20 | ((long) z & 0xFFFFF);
    }

    @Override
    public void collectBoxes(Aabb r, List<Aabb> out) {
        for (int x = (int) Math.floor(r.minX()); x <= (int) Math.floor(r.maxX()); x++)
            for (int y = (int) Math.floor(r.minY()); y <= (int) Math.floor(r.maxY()); y++)
                for (int z = (int) Math.floor(r.minZ()); z <= (int) Math.floor(r.maxZ()); z++)
                    if (solid.contains(key(x, y, z))) out.add(new Aabb(x, y, z, x + 1, y + 1, z + 1));
    }
}
