package dev.physicssaber.lab;

import dev.physicssaber.config.SaberConfig;
import dev.physicssaber.core.fragment.FragmentShape;
import dev.physicssaber.core.geometry.Plane;
import dev.physicssaber.core.geometry.TestShapes;
import dev.physicssaber.core.geometry.TriMesh;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.entity.FragmentEntity;
import dev.physicssaber.server.CutFx;
import dev.physicssaber.server.ServerPhysics;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.Vec3;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.function.Predicate;

/** Server-side geometry-laboratory operations, shared by commands and GameTests. */
public final class LabOps {
    private LabOps() {}

    public record CutReport(int fragmentsCut, List<FragmentEntity> pieces) {}

    /** Test cube of edge {@code size}; integral sizes are built from unit cells so textures tile per block. */
    public static TriMesh labCube(double size) {
        long n = Math.round(size);
        if (n >= 1 && Math.abs(size - n) < 1e-9) {
            return TestShapes.box((int) n, (int) n, (int) n, 1).translated(new Vector3(-n / 2.0, -n / 2.0, -n / 2.0));
        }
        return TestShapes.cube(size);
    }

    /** Spawns a lab shape with its centre of mass at {@code center}. Persistent shapes never expire. */
    public static FragmentEntity spawnShape(ServerLevel level, TriMesh mesh, Vec3 center, BlockState material,
                                            Quaternion orientation, boolean persistent) {
        FragmentShape shape = FragmentShape.fromMesh(mesh, null);
        int lifetime = persistent ? 0 : SaberConfig.lifetimePolicy().lifetimeTicks(shape.volume());
        FragmentEntity e = FragmentEntity.create(level, shape, material, new Vector3(center.x, center.y, center.z),
                orientation, Vector3.ZERO, Vector3.ZERO, Map.of(), lifetime);
        level.addFreshEntity(e);
        return e;
    }

    /** Cuts every fragment accepted by {@code filter} with one plane (one cut serial for the whole slice). */
    public static CutReport cut(ServerLevel level, Plane plane, Predicate<FragmentEntity> filter) {
        ServerPhysics physics = ServerPhysics.get(level);
        int serial = physics.nextCutSerial();
        int max = SaberConfig.MAX_FRAGMENTS_PER_LEVEL.get();
        int cut = 0;
        List<FragmentEntity> pieces = new ArrayList<>();
        for (FragmentEntity f : physics.fragments()) {
            if (!filter.test(f)) continue;
            if (physics.bodyCount() >= max) break;
            List<FragmentEntity> created = f.cut(plane, serial);
            if (!created.isEmpty()) {
                cut++;
                pieces.addAll(created);
                CutFx.emit(level, plane, serial, created, null);
            }
        }
        return new CutReport(cut, pieces);
    }

    /**
     * A "slash" plane through the viewer's eye that contains the view direction, rotated about the
     * view axis by {@code angleDegrees} (0 = vertical slice, 90 = horizontal slice).
     */
    public static Plane viewSlicePlane(Vec3 eye, Vec3 look, double angleDegrees) {
        Vector3 f = new Vector3(look.x, look.y, look.z).normalize();
        Vector3 right = f.cross(Vector3.UNIT_Y);
        if (right.lengthSquared() < 1e-6) right = Vector3.UNIT_X; else right = right.normalize();
        Vector3 normal = Quaternion.fromAxisAngle(f, Math.toRadians(angleDegrees)).rotate(right);
        return Plane.throughPoint(normal, new Vector3(eye.x, eye.y, eye.z));
    }
}
