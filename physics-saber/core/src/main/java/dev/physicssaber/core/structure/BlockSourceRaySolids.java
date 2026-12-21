package dev.physicssaber.core.structure;

import dev.physicssaber.core.collision.Aabb;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.core.visibility.RaySolids;
import dev.physicssaber.core.visibility.SolidInterval;
import dev.physicssaber.core.visibility.Visibility;

import java.util.List;

/**
 * Exact ray/solid intersections against the blocks of a {@link BlockSource}: the ray walks the block
 * grid one block at a time (Amanatides-Woo) and intersects each non-empty block's boxes. Cuttable
 * blocks give cuttable intervals and obstacles give obstacle intervals, each with its entry normal.
 */
public final class BlockSourceRaySolids implements RaySolids {
    private static final int MAX_STEPS = 4096;
    private final BlockSource source;

    public BlockSourceRaySolids(BlockSource source) {
        this.source = source;
    }

    @Override
    public void collect(Vector3 o, Vector3 d, double maxT, List<SolidInterval> out) {
        int x = (int) Math.floor(o.x()), y = (int) Math.floor(o.y()), z = (int) Math.floor(o.z());
        int sx = d.x() > 0 ? 1 : -1, sy = d.y() > 0 ? 1 : -1, sz = d.z() > 0 ? 1 : -1;
        double tdx = Math.abs(d.x()) < 1e-12 ? Double.POSITIVE_INFINITY : Math.abs(1 / d.x());
        double tdy = Math.abs(d.y()) < 1e-12 ? Double.POSITIVE_INFINITY : Math.abs(1 / d.y());
        double tdz = Math.abs(d.z()) < 1e-12 ? Double.POSITIVE_INFINITY : Math.abs(1 / d.z());
        double tmx = Double.isInfinite(tdx) ? Double.POSITIVE_INFINITY : (sx > 0 ? x + 1 - o.x() : o.x() - x) * tdx;
        double tmy = Double.isInfinite(tdy) ? Double.POSITIVE_INFINITY : (sy > 0 ? y + 1 - o.y() : o.y() - y) * tdy;
        double tmz = Double.isInfinite(tdz) ? Double.POSITIVE_INFINITY : (sz > 0 ? z + 1 - o.z() : o.z() - z) * tdz;
        double t = 0;
        for (int step = 0; step < MAX_STEPS && t <= maxT; step++) {
            BlockSample s = source.sample(x, y, z);
            if (s == null) s = BlockSample.SOLID_OBSTACLE;
            if (!s.isEmpty()) {
                int kind = s.isCuttable() ? SolidInterval.CUTTABLE : SolidInterval.OBSTACLE;
                for (Aabb b : s.boxes()) {
                    SolidInterval i = Visibility.boxInterval(o, d,
                            new Aabb(x + b.minX(), y + b.minY(), z + b.minZ(), x + b.maxX(), y + b.maxY(), z + b.maxZ()), maxT, kind, null);
                    if (i != null) out.add(i);
                }
            }
            if (tmx < tmy && tmx < tmz) { t = tmx; tmx += tdx; x += sx; }
            else if (tmy < tmz) { t = tmy; tmy += tdy; y += sy; }
            else { t = tmz; tmz += tdz; z += sz; }
        }
    }
}
