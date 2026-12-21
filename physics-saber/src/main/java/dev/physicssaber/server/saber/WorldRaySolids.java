package dev.physicssaber.server.saber;

import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.core.structure.BlockSource;
import dev.physicssaber.core.structure.BlockSourceRaySolids;
import dev.physicssaber.core.visibility.RaySolids;
import dev.physicssaber.core.visibility.SolidInterval;
import dev.physicssaber.core.visibility.Visibility;
import dev.physicssaber.entity.FragmentEntity;
import net.minecraft.world.phys.Vec3;
import org.jetbrains.annotations.Nullable;

import java.util.List;

/**
 * Exact ray/solid intersections in a live level, for {@link Visibility}:
 * <ul>
 *   <li>blocks along the ray (optional), from a {@link BlockSource} such as
 *       {@link dev.physicssaber.server.structure.LevelBlockSource}: their outline boxes, cuttable or obstacle;</li>
 *   <li>fragments: their actual triangle meshes at their current pose, which count as cuttable. The
 *       interval owner is the {@link FragmentEntity}, so callers can tell which fragments a ray reached.</li>
 * </ul>
 */
public final class WorldRaySolids implements RaySolids {
    @Nullable private final RaySolids blocks;
    private final List<FragmentEntity> fragments;

    public WorldRaySolids(@Nullable BlockSource blocks, List<FragmentEntity> fragments) {
        this.blocks = blocks == null ? null : new BlockSourceRaySolids(blocks);
        this.fragments = fragments;
    }

    @Override
    public void collect(Vector3 o, Vector3 d, double maxT, List<SolidInterval> out) {
        if (blocks != null) blocks.collect(o, d, maxT, out);
        for (FragmentEntity f : fragments) {
            if (f.isRemoved()) continue;
            Vec3 p = f.position();
            Vector3 c = new Vector3(p.x, p.y, p.z);
            // Bounding-sphere rejection before testing triangles.
            Vector3 rel = c.sub(o);
            double along = Math.max(0, Math.min(maxT, rel.dot(d)));
            double r = f.boundingRadius();
            if (rel.sub(d.scale(along)).lengthSquared() > r * r) continue;
            Visibility.rayMesh(o, d, maxT, f.mesh(), c, f.orientation(), SolidInterval.CUTTABLE, f, out);
        }
    }
}
