package dev.physicssaber.gametest;

import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.config.SaberConfig;
import dev.physicssaber.core.blade.BladeSwing;
import dev.physicssaber.core.geometry.MeshValidation;
import dev.physicssaber.core.geometry.SurfaceIds;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.core.physics.RigidBody;
import dev.physicssaber.core.structure.StructureCut;
import dev.physicssaber.entity.FragmentEntity;
import dev.physicssaber.registry.ModEntities;
import dev.physicssaber.server.ServerPhysics;
import dev.physicssaber.server.saber.SaberCutService;
import io.netty.buffer.Unpooled;
import net.minecraft.core.BlockPos;
import net.minecraft.gametest.framework.GameTest;
import net.minecraft.gametest.framework.GameTestHelper;
import net.minecraft.nbt.CompoundTag;
import net.minecraft.network.RegistryFriendlyByteBuf;
import net.minecraft.world.level.block.Block;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.phys.Vec3;
import net.neoforged.neoforge.gametest.GameTestHolder;
import net.neoforged.neoforge.gametest.PrefixGameTestTemplate;

import java.util.Arrays;
import java.util.List;

/**
 * Structure cutting on a real (headless) server: a multi-block wall becomes unified geometry and an
 * arbitrary-angle swing separates it into large intact rigid bodies, with only the affected blocks
 * replaced. Template "lab_floor" (stone floor at helper y = 1). The walls stand on a bedrock course,
 * an uncuttable obstacle, so they are anchored whatever lies under the test structure.
 */
@GameTestHolder(PhysicsSaber.MOD_ID)
@PrefixGameTestTemplate(false)
public final class StructureGameTests {
    private static final String FLOOR = "lab_floor";
    /** Wall: blocks x 2..6, y 3..7 (helper), standing on bedrock at y = 2. */
    private static final int X0 = 2, Y0 = 3, SIZE = 5, Z_FRONT = 4;

    private StructureGameTests() {}

    private static void buildWall(GameTestHelper h, int thickness) {
        for (int x = X0; x < X0 + SIZE; x++) {
            for (int z = Z_FRONT; z < Z_FRONT + thickness; z++) {
                h.setBlock(new BlockPos(x, Y0 - 1, z), Blocks.BEDROCK);
                for (int y = Y0; y < Y0 + SIZE; y++) h.setBlock(new BlockPos(x, y, z), Blocks.BRICKS);
            }
        }
    }

    /** A swing from 3 blocks in front of the wall's centre, at a 135-degree screen angle: the plane runs along the wall's diagonal. */
    private static SaberCutService.StructureReport diagonalSwing(GameTestHelper h) {
        Vec3 eye = h.absoluteVec(new Vec3(X0 + SIZE / 2.0, Y0 + SIZE / 2.0, Z_FRONT - 3.0));
        BladeSwing swing = BladeSwing.fromScreenAngle(new Vector3(eye.x, eye.y, eye.z), new Vector3(0, 0, 1), Math.toRadians(135),
                SaberConfig.BLADE_REACH.get(), Math.toRadians(SaberConfig.BLADE_HALF_ARC.get()));
        ServerPhysics physics = ServerPhysics.get(h.getLevel());
        return SaberCutService.cutStructure(h.getLevel(), swing, physics.nextCutSerial(), physics);
    }

    /** Helper-space block above the diagonal y = x + 1 (the upper-left triangle, diagonal excluded). */
    private static boolean aboveDiagonal(int x, int y) { return y - Y0 > x - X0; }
    private static boolean onDiagonal(int x, int y) { return y - Y0 == x - X0; }

    @GameTest(template = FLOOR, timeoutTicks = 260)
    public static void diagonalSwingSeparatesTheWallIntoOneIntactBody(GameTestHelper h) {
        FragmentEntity[] piece = new FragmentEntity[1];
        double[] startY = new double[1];
        h.runAtTickTime(1, () -> buildWall(h, 1));
        h.runAtTickTime(3, () -> {
            SaberCutService.StructureReport r = diagonalSwing(h);
            h.assertTrue(r.outcome() == StructureCut.Outcome.SEPARATED, "separated, got " + r.outcome() + " " + r.note());
            h.assertTrue(r.free().size() == 1, "one intact piece, not one per block: " + r.free().size());
            FragmentEntity f = r.free().get(0);
            h.assertTrue(Math.abs(f.volume() - 12.5) < 1e-6, "the whole upper-left triangle: volume " + f.volume());
            h.assertTrue(f.paletteSize() == 1 && f.material().is(Blocks.BRICKS), "keeps its bricks");
            h.assertTrue(MeshValidation.isClosedManifold(f.mesh()), "closed mesh");
            h.assertTrue(r.removedBlocks() == 15, "10 blocks above the diagonal + 5 on it removed: " + r.removedBlocks());
            h.assertTrue(r.stubs().size() == 5, "5 anchored half-block stubs: " + r.stubs().size());
            for (FragmentEntity s : r.stubs()) {
                h.assertTrue(s.isStatic() && s.getType() == ModEntities.PERSISTENT_FRAGMENT.get(), "stubs are static and saved");
                h.assertTrue(Math.abs(s.volume() - 0.5) < 1e-6, "half a block each: " + s.volume());
            }
            // World state: removed where the fragments are, untouched elsewhere.
            for (int x = X0; x < X0 + SIZE; x++) for (int y = Y0; y < Y0 + SIZE; y++) {
                BlockPos p = new BlockPos(x, y, Z_FRONT);
                if (aboveDiagonal(x, y) || onDiagonal(x, y)) h.assertBlockPresent(Blocks.AIR, p);
                else h.assertBlockPresent(Blocks.BRICKS, p);
            }
            piece[0] = f;
            startY[0] = f.position().y;
        });
        h.runAtTickTime(240, () -> {
            FragmentEntity f = piece[0];
            h.assertTrue(!f.isRemoved() && f.body() != null, "the piece is still one simulated body");
            h.assertTrue(f.position().y < startY[0] - 0.5, "it slid down the cut and fell: " + (startY[0] - f.position().y));
            double floorTop = h.absoluteVec(new Vec3(0, 2, 0)).y;
            RigidBody b = f.body();
            double low = Double.POSITIVE_INFINITY;
            for (Vector3 v : b.hull.vertices()) low = Math.min(low, b.localToWorld(v).y());
            h.assertTrue(low > floorTop - 0.1, "not sunk into the floor: lowest " + low + " floor " + floorTop);
            for (int x = X0; x < X0 + SIZE; x++) for (int y = Y0; y < Y0 + SIZE; y++)
                if (!aboveDiagonal(x, y) && !onDiagonal(x, y)) h.assertBlockPresent(Blocks.BRICKS, new BlockPos(x, y, Z_FRONT));
            h.succeed();
        });
    }

    @GameTest(template = FLOOR, timeoutTicks = 40)
    public static void aThreeLayerWallIsOnlyCutInItsFrontLayer(GameTestHelper h) {
        h.runAtTickTime(1, () -> buildWall(h, 3));
        h.runAtTickTime(3, () -> {
            int before = ServerPhysics.get(h.getLevel()).bodyCount();
            SaberCutService.StructureReport r = diagonalSwing(h);
            h.assertTrue(r.outcome() == StructureCut.Outcome.NO_SEPARATION,
                    "the front layer is cut but held by the layers behind: " + r.outcome());
            h.assertTrue(r.removedBlocks() == 0 && r.free().isEmpty() && r.stubs().isEmpty(), "nothing changes");
            h.assertTrue(ServerPhysics.get(h.getLevel()).bodyCount() == before, "no bodies created");
            for (int x = X0; x < X0 + SIZE; x++) for (int y = Y0; y < Y0 + SIZE; y++) for (int z = Z_FRONT; z < Z_FRONT + 3; z++)
                h.assertBlockPresent(Blocks.BRICKS, new BlockPos(x, y, z));
            h.succeed();
        });
    }

    @GameTest(template = FLOOR, timeoutTicks = 40)
    public static void stubsAndMultiMaterialPiecesSurviveSavingAndSync(GameTestHelper h) {
        h.runAtTickTime(1, () -> {
            buildWall(h, 1);
            h.setBlock(new BlockPos(X0, Y0 + 4, Z_FRONT), Blocks.GLASS);   // top-left corner: glass
            h.setBlock(new BlockPos(X0 + 1, Y0 + 3, Z_FRONT), Blocks.OAK_PLANKS);
        });
        h.runAtTickTime(3, () -> {
            SaberCutService.StructureReport r = diagonalSwing(h);
            h.assertTrue(r.free().size() == 1, "one piece");
            FragmentEntity piece = r.free().get(0);
            List<Block> blocks = Arrays.stream(piece.palette()).map(s -> s.getBlock()).toList();
            h.assertTrue(blocks.contains(Blocks.GLASS) && blocks.contains(Blocks.OAK_PLANKS) && blocks.contains(Blocks.BRICKS),
                    "one body, three materials: " + blocks);
            // Every original face points at a palette entry that holds the block that was there.
            for (int t = 0; t < piece.mesh().triangleCount(); t++)
                h.assertTrue(SurfaceIds.material(piece.mesh().surface(t)) < piece.paletteSize(), "palette index in range");

            // Spawn data (what clients receive) keeps the palette and the static flag.
            for (FragmentEntity e : List.of(piece, r.stubs().get(0))) {
                RegistryFriendlyByteBuf buf = new RegistryFriendlyByteBuf(Unpooled.buffer(), h.getLevel().registryAccess());
                e.writeSpawnData(buf);
                FragmentEntity client = new FragmentEntity(e.isStatic() ? ModEntities.PERSISTENT_FRAGMENT.get() : ModEntities.FRAGMENT.get(), h.getLevel());
                client.readSpawnData(buf);
                h.assertTrue(buf.readableBytes() == 0, "all spawn bytes consumed");
                h.assertTrue(Arrays.equals(client.palette(), e.palette()), "palette synced");
                h.assertTrue(client.isStatic() == e.isStatic(), "static flag synced");
                h.assertTrue(client.mesh().triangleCount() == e.mesh().triangleCount(), "mesh synced");
            }

            // A stub saves with the world and loads back as the same anchored geometry.
            FragmentEntity stub = r.stubs().get(0);
            CompoundTag tag = new CompoundTag();
            stub.saveWithoutId(tag);
            FragmentEntity loaded = new FragmentEntity(ModEntities.PERSISTENT_FRAGMENT.get(), h.getLevel());
            loaded.load(tag);
            h.assertTrue(loaded.isStatic(), "still static");
            h.assertTrue(Arrays.equals(loaded.occupiedBlocks(), stub.occupiedBlocks()), "still stands in for its block");
            h.assertTrue(Arrays.equals(loaded.palette(), stub.palette()), "palette saved");
            h.assertTrue(Math.abs(loaded.volume() - stub.volume()) < 1e-4, "geometry saved: " + loaded.volume());
            h.assertTrue(loaded.position().distanceTo(stub.position()) < 1e-4, "position saved");
            h.assertTrue(loaded.cutTimes().equals(stub.cutTimes()), "thermal state saved");
            h.succeed();
        });
    }
}
