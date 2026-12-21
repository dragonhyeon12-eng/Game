package dev.physicssaber.gametest;

import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.core.fragment.FragmentShape;
import dev.physicssaber.core.geometry.MassProperties;
import dev.physicssaber.core.geometry.Plane;
import dev.physicssaber.core.geometry.TestShapes;
import dev.physicssaber.core.geometry.TriMesh;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.core.physics.RigidBody;
import dev.physicssaber.entity.FragmentEntity;
import dev.physicssaber.lab.LabOps;
import dev.physicssaber.registry.ModEntities;
import dev.physicssaber.server.saber.SaberCutService;
import io.netty.buffer.Unpooled;
import net.minecraft.core.BlockPos;
import net.minecraft.gametest.framework.GameTest;
import net.minecraft.gametest.framework.GameTestHelper;
import net.minecraft.network.RegistryFriendlyByteBuf;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.phys.Vec3;
import net.neoforged.neoforge.gametest.GameTestHolder;
import net.neoforged.neoforge.gametest.PrefixGameTestTemplate;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;

/**
 * In-game verification on a real (headless) server. Structure "lab_floor": 9x8x9 with a stone
 * floor layer. In 1.21.1 test structures are placed one block above the structure-block position
 * that {@link GameTestHelper#absolutePos} is relative to, so in helper coordinates the floor blocks
 * are at y = 1 and the floor's top surface at y = 2.
 * Run with {@code ./gradlew runGameTestServer}.
 */
@GameTestHolder(PhysicsSaber.MOD_ID)
@PrefixGameTestTemplate(false)
public final class FragmentGameTests {
    private static final String FLOOR = "lab_floor";

    private FragmentGameTests() {}

    private static final int FLOOR_LAYER_Y = 1;

    private static double floorTop(GameTestHelper h) { return h.absoluteVec(new Vec3(0, FLOOR_LAYER_Y + 1, 0)).y; }

    private static double lowestY(RigidBody b) {
        double m = Double.POSITIVE_INFINITY;
        for (Vector3 v : b.hull.vertices()) m = Math.min(m, b.localToWorld(v).y());
        return m;
    }

    private static void assertResting(GameTestHelper h, List<FragmentEntity> frags) {
        double top = floorTop(h);
        for (FragmentEntity f : frags) {
            h.assertTrue(!f.isRemoved() && f.body() != null, "fragment still simulated");
            RigidBody b = f.body();
            h.assertTrue(b.isSleeping(), "fragment came to rest (asleep): v=" + b.velocity.length());
            double low = lowestY(b);
            h.assertTrue(Math.abs(low - top) < 0.05, "fragment rests on the floor, lowest y=" + low + " floor=" + top);
        }
    }

    @GameTest(template = FLOOR, timeoutTicks = 300)
    public static void cubeCutIntoTwoBodiesThatSettleAndCool(GameTestHelper h) {
        List<FragmentEntity> pieces = new ArrayList<>();
        FragmentEntity[] cube = new FragmentEntity[1];
        h.runAtTickTime(1, () -> cube[0] = LabOps.spawnShape(h.getLevel(), LabOps.labCube(1), h.absoluteVec(new Vec3(4.5, 4.0, 4.5)),
                Blocks.STONE.defaultBlockState(), Quaternion.fromAxisAngle(Vector3.UNIT_Y, 0.3), true));
        h.runAtTickTime(8, () -> {
            Vec3 p = cube[0].position();
            Plane plane = Plane.throughPoint(new Vector3(1, 0.35, 0.2), new Vector3(p.x, p.y, p.z));
            LabOps.CutReport r = LabOps.cut(h.getLevel(), plane, f -> f == cube[0]);
            h.assertTrue(r.fragmentsCut() == 1 && r.pieces().size() == 2, "one cube -> two pieces, got " + r.pieces().size());
            h.assertTrue(cube[0].isRemoved(), "original replaced by its pieces");
            double vol = r.pieces().stream().mapToDouble(FragmentEntity::volume).sum();
            h.assertTrue(Math.abs(vol - 1.0) < 1e-6, "volume conserved: " + vol);
            pieces.addAll(r.pieces());
        });
        h.runAtTickTime(12, () -> {
            for (FragmentEntity f : pieces) {
                h.assertTrue(f.maxHeat() > 0.9, "fresh cut glows (server thermal state): " + f.maxHeat());
                h.assertTrue(f.lifetimeTicks() > 0, "cut pieces are temporary");
            }
        });
        h.runAtTickTime(220, () -> {
            assertResting(h, pieces);
            for (FragmentEntity f : pieces) h.assertTrue(f.maxHeat() == 0, "cut surface cooled to black after ~6.5 s");
            h.assertTrue(pieces.get(0).position().distanceTo(pieces.get(1).position()) > 0.2, "pieces are separate bodies");
            h.succeed();
        });
    }

    @GameTest(template = FLOOR, timeoutTicks = 300)
    public static void uShapeCutThroughArmsGivesThreeBodies(GameTestHelper h) {
        List<FragmentEntity> pieces = new ArrayList<>();
        TriMesh u = TestShapes.uShape(0.5);
        Vector3 com = MassProperties.of(u).centroid();
        FragmentEntity[] shape = new FragmentEntity[1];
        h.runAtTickTime(1, () -> shape[0] = LabOps.spawnShape(h.getLevel(), u, h.absoluteVec(new Vec3(4.5, 4.5, 4.5)),
                Blocks.STONE_BRICKS.defaultBlockState(), Quaternion.IDENTITY, true));
        h.runAtTickTime(3, () -> {
            // Horizontal plane at local height 1.0 (arms span 0.5..1.5) while the shape is still upright.
            double y = shape[0].position().y + (1.0 - com.y());
            LabOps.CutReport r = LabOps.cut(h.getLevel(), new Plane(Vector3.UNIT_Y, y), f -> f == shape[0]);
            h.assertTrue(r.pieces().size() == 3, "two arm tips + base, got " + r.pieces().size());
            List<Double> vols = r.pieces().stream().map(FragmentEntity::volume).sorted().toList();
            h.assertTrue(Math.abs(vols.get(0) - 0.125) < 1e-3 && Math.abs(vols.get(1) - 0.125) < 1e-3
                    && Math.abs(vols.get(2) - 0.625) < 1e-3, "component volumes " + vols);
            pieces.addAll(r.pieces());
        });
        h.runAtTickTime(240, () -> {
            // The arm tips may legitimately come to rest on the arm stumps of the base (base height
            // is exactly 1.0), so require rest without sinking, and the base itself on the floor.
            double top = floorTop(h);
            for (FragmentEntity f : pieces) {
                h.assertTrue(f.body() != null && f.body().isSleeping(), "piece at rest");
                h.assertTrue(lowestY(f.body()) > top - 0.05, "piece not sunk into the floor: " + lowestY(f.body()));
            }
            FragmentEntity base = pieces.stream().max(Comparator.comparingDouble(FragmentEntity::volume)).orElseThrow();
            h.assertTrue(Math.abs(lowestY(base.body()) - top) < 0.05, "base on the floor: " + lowestY(base.body()));
            h.succeed();
        });
    }

    @GameTest(template = FLOOR, timeoutTicks = 300)
    public static void smallFragmentsCoolAndExpireAfterTenSeconds(GameTestHelper h) {
        List<FragmentEntity> pieces = new ArrayList<>();
        FragmentEntity[] cube = new FragmentEntity[1];
        long[] cutTick = new long[1];
        h.runAtTickTime(1, () -> cube[0] = LabOps.spawnShape(h.getLevel(), LabOps.labCube(0.3), h.absoluteVec(new Vec3(4.5, 2.5, 4.5)),
                Blocks.OAK_PLANKS.defaultBlockState(), Quaternion.IDENTITY, true));
        h.runAtTickTime(5, () -> {
            Vec3 p = cube[0].position();
            LabOps.CutReport r = LabOps.cut(h.getLevel(), Plane.throughPoint(new Vector3(0.2, 1, 0.1), new Vector3(p.x, p.y, p.z)), f -> f == cube[0]);
            h.assertTrue(r.pieces().size() == 2, "two pieces");
            pieces.addAll(r.pieces());
            cutTick[0] = h.getLevel().getGameTime();
            for (FragmentEntity f : pieces) h.assertTrue(f.lifetimeTicks() == 200, "small class = 10 s, got " + f.lifetimeTicks());
        });
        h.runAtTickTime(5 + 70, () -> {
            for (FragmentEntity f : pieces) {
                double heat = f.maxHeat();
                h.assertTrue(heat > 0.05 && heat < 0.95, "cooling in progress at 3.5 s: " + heat);
            }
        });
        h.runAtTickTime(5 + 195, () -> {
            for (FragmentEntity f : pieces) h.assertTrue(!f.isRemoved(), "still alive just before 10 s");
        });
        h.runAtTickTime(5 + 205, () -> {
            for (FragmentEntity f : pieces) h.assertTrue(f.isRemoved(), "expired after its 10 s lifetime");
            h.succeed();
        });
    }

    @GameTest(template = FLOOR, timeoutTicks = 60)
    public static void spawnDataRoundTripsGeometryAndThermalState(GameTestHelper h) {
        var level = h.getLevel();
        FragmentShape shape = FragmentShape.fromMesh(TestShapes.uShape(0.5), null);
        FragmentEntity server = FragmentEntity.create(level, shape, Blocks.GRASS_BLOCK.defaultBlockState(),
                new Vector3(1, 2, 3), Quaternion.fromAxisAngle(new Vector3(1, 1, 0), 0.7), Vector3.ZERO, Vector3.ZERO,
                Map.of(), 1234);
        RegistryFriendlyByteBuf buf = new RegistryFriendlyByteBuf(Unpooled.buffer(), level.registryAccess());
        server.writeSpawnData(buf);
        int bytes = buf.readableBytes();
        FragmentEntity client = new FragmentEntity(ModEntities.FRAGMENT.get(), level);
        client.readSpawnData(buf);
        h.assertTrue(buf.readableBytes() == 0, "all spawn bytes consumed");
        h.assertTrue(client.mesh().triangleCount() == shape.localMesh().triangleCount(), "triangles survive");
        h.assertTrue(client.mesh().vertexCount() == shape.localMesh().vertexCount(), "vertices survive");
        for (int v = 0; v < client.mesh().vertexCount(); v++) {
            h.assertTrue(client.mesh().vertex(v).distance(shape.localMesh().vertex(v)) < 1e-6, "vertex positions survive");
        }
        h.assertTrue(client.material() == Blocks.GRASS_BLOCK.defaultBlockState(), "material survives");
        h.assertTrue(client.lifetimeTicks() == 1234, "lifetime survives");
        h.assertTrue(Math.abs(client.orientation().dot(server.orientation())) > 0.9999, "orientation survives");
        h.assertTrue(bytes < 8192, "compact spawn payload: " + bytes + " bytes");
        h.succeed();
    }

    @GameTest(template = FLOOR, timeoutTicks = 200)
    public static void sleepingFragmentFallsWhenItsSupportIsRemoved(GameTestHelper h) {
        FragmentEntity[] cube = new FragmentEntity[1];
        h.runAtTickTime(1, () -> cube[0] = LabOps.spawnShape(h.getLevel(), LabOps.labCube(0.5), h.absoluteVec(new Vec3(4.5, 2.6, 4.5)),
                Blocks.STONE.defaultBlockState(), Quaternion.IDENTITY, true));
        h.runAtTickTime(60, () -> {
            h.assertTrue(cube[0].body().isSleeping(), "settled and asleep before the floor is removed");
            for (int x = 3; x <= 5; x++) for (int z = 3; z <= 5; z++) h.setBlock(new BlockPos(x, FLOOR_LAYER_Y, z), Blocks.AIR.defaultBlockState());
        });
        h.runAtTickTime(110, () -> {
            h.assertTrue(cube[0].position().y < floorTop(h) - 0.3, "fell through the hole: y=" + cube[0].position().y);
            cube[0].discard();
            h.succeed();
        });
    }

    /**
     * Milestone 2: the saber swing goes through the server path (blade plane from eye + look +
     * screen angle, ray fan, first solid run) and cuts only what the blade actually reaches: a cube
     * directly in front is cut, an identical cube hidden behind it in the same plane is not.
     */
    @GameTest(template = FLOOR, timeoutTicks = 60)
    public static void saberSwingCutsTheVisibleFragmentButNotTheOccludedOne(GameTestHelper h) {
        FragmentEntity[] cubes = new FragmentEntity[2];
        h.runAtTickTime(1, () -> {
            cubes[0] = LabOps.spawnShape(h.getLevel(), LabOps.labCube(0.8), h.absoluteVec(new Vec3(4.5, 3.5, 3.0)),
                    Blocks.STONE.defaultBlockState(), Quaternion.IDENTITY, false);
            cubes[1] = LabOps.spawnShape(h.getLevel(), LabOps.labCube(0.8), h.absoluteVec(new Vec3(4.5, 3.5, 5.0)),
                    Blocks.OAK_PLANKS.defaultBlockState(), Quaternion.IDENTITY, false);
        });
        h.runAtTickTime(3, () -> {
            Vec3 eye = h.absoluteVec(new Vec3(4.5, 3.5, 0.5));
            // Looking +Z straight through both cubes, vertical swing (screen angle 90 degrees).
            SaberCutService.Report r = SaberCutService.swing(h.getLevel(), new Vector3(eye.x, eye.y, eye.z),
                    new Vector3(0, 0, 1), Math.PI / 2, false); // fragments only: leave neighbouring tests' blocks alone
            h.assertTrue(r.fragmentsCut() == 1, "only the front cube is cut, got " + r.fragmentsCut());
            h.assertTrue(cubes[0].isRemoved(), "front cube replaced by its pieces");
            h.assertTrue(!cubes[1].isRemoved(), "occluded cube behind it is untouched");
            h.assertTrue(r.pieces().size() == 2, "two halves, got " + r.pieces().size());
            for (FragmentEntity f : r.pieces()) h.assertTrue(Math.abs(f.volume() - 0.256) < 1e-3, "halves: " + f.volume());
            for (FragmentEntity f : r.pieces()) f.discard();
            cubes[1].discard();
            h.succeed();
        });
    }
}
