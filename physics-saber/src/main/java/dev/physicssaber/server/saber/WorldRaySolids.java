package dev.physicssaber.server.saber;

import dev.physicssaber.core.collision.Aabb;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.core.visibility.RaySolids;
import dev.physicssaber.core.visibility.SolidInterval;
import dev.physicssaber.core.visibility.Visibility;
import dev.physicssaber.entity.FragmentEntity;
import dev.physicssaber.server.structure.BlockClassifier;
import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.phys.AABB;
import net.minecraft.world.phys.Vec3;

import java.util.List;

/**
 * Exact ray/solid intersections in a live level, for {@link Visibility}:
 * <ul>
 *   <li>blocks along the ray, walked one block at a time, using their outline boxes, with the kind
 *       taken from {@link BlockClassifier};</li>
 *   <li>fragments (their actual triangle meshes at their current pose), which count as cuttable.</li>
 * </ul>
 * Unloaded positions are obstacles.
 */
public final class WorldRaySolids implements RaySolids {
    private final ServerLevel level;
    private final List<FragmentEntity> fragments;

    public WorldRaySolids(ServerLevel level, List<FragmentEntity> fragments) {
        this.level = level;
        this.fragments = fragments;
    }

    @Override
    public void collect(Vector3 o, Vector3 d, double maxT, List<SolidInterval> out) {
        walkBlocks(o, d, maxT, out);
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

    /** Amanatides-Woo traversal of the block grid. */
    private void walkBlocks(Vector3 o, Vector3 d, double maxT, List<SolidInterval> out) {
        int x = (int) Math.floor(o.x()), y = (int) Math.floor(o.y()), z = (int) Math.floor(o.z());
        int sx = d.x() > 0 ? 1 : -1, sy = d.y() > 0 ? 1 : -1, sz = d.z() > 0 ? 1 : -1;
        double tdx = Math.abs(d.x()) < 1e-12 ? Double.POSITIVE_INFINITY : Math.abs(1 / d.x());
        double tdy = Math.abs(d.y()) < 1e-12 ? Double.POSITIVE_INFINITY : Math.abs(1 / d.y());
        double tdz = Math.abs(d.z()) < 1e-12 ? Double.POSITIVE_INFINITY : Math.abs(1 / d.z());
        double tmx = Double.isInfinite(tdx) ? Double.POSITIVE_INFINITY : ((sx > 0 ? x + 1 - o.x() : o.x() - x) * tdx);
        double tmy = Double.isInfinite(tdy) ? Double.POSITIVE_INFINITY : ((sy > 0 ? y + 1 - o.y() : o.y() - y) * tdy);
        double tmz = Double.isInfinite(tdz) ? Double.POSITIVE_INFINITY : ((sz > 0 ? z + 1 - o.z() : o.z() - z) * tdz);
        BlockPos.MutableBlockPos pos = new BlockPos.MutableBlockPos();
        double t = 0;
        for (int guard = 0; guard < 4096 && t <= maxT; guard++) {
            pos.set(x, y, z);
            BlockClassifier.Result r = level.isLoaded(pos)
                    ? BlockClassifier.classify(level, pos, level.getBlockState(pos))
                    : BlockClassifier.unloaded();
            if (r.kind() != BlockClassifier.Kind.EMPTY) {
                int kind = r.kind() == BlockClassifier.Kind.CUTTABLE ? SolidInterval.CUTTABLE : SolidInterval.OBSTACLE;
                BlockPos owner = pos.immutable();
                for (AABB b : r.boxes()) {
                    double[] hit = Visibility.rayBox(o, d, new Aabb(x + b.minX, y + b.minY, z + b.minZ, x + b.maxX, y + b.maxY, z + b.maxZ), maxT);
                    if (hit != null) out.add(new SolidInterval(hit[0], hit[1], kind, owner));
                }
            }
            if (tmx < tmy && tmx < tmz) { t = tmx; tmx += tdx; x += sx; }
            else if (tmy < tmz) { t = tmy; tmy += tdy; y += sy; }
            else { t = tmz; tmz += tdz; z += sz; }
        }
    }
}
