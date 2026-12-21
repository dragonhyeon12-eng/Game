package dev.physicssaber.core.physics;

import dev.physicssaber.core.collision.Aabb;
import dev.physicssaber.core.collision.StaticWorld;

import java.util.HashSet;
import java.util.List;
import java.util.Set;

/** Test fixture: a set of full unit blocks, like a Minecraft world. */
public final class GridWorld implements StaticWorld {
    private final Set<Long> solid = new HashSet<>();

    public GridWorld fill(int x0, int y0, int z0, int x1, int y1, int z1) {
        for (int x = x0; x <= x1; x++) for (int y = y0; y <= y1; y++) for (int z = z0; z <= z1; z++) solid.add(key(x, y, z));
        return this;
    }

    public GridWorld clear(int x, int y, int z) {
        solid.remove(key(x, y, z));
        return this;
    }

    private static long key(int x, int y, int z) { return ((long) x & 0xFFFFF) << 40 | ((long) y & 0xFFFFF) << 20 | ((long) z & 0xFFFFF); }

    @Override
    public void collectBoxes(Aabb r, List<Aabb> out) {
        for (int x = (int) Math.floor(r.minX()); x <= (int) Math.floor(r.maxX()); x++)
            for (int y = (int) Math.floor(r.minY()); y <= (int) Math.floor(r.maxY()); y++)
                for (int z = (int) Math.floor(r.minZ()); z <= (int) Math.floor(r.maxZ()); z++)
                    if (solid.contains(key(x, y, z))) out.add(new Aabb(x, y, z, x + 1, y + 1, z + 1));
    }

    /** Flat floor whose top surface is y = 0. */
    public static GridWorld floor() { return new GridWorld().fill(-10, -1, -10, 10, -1, 10); }
}
