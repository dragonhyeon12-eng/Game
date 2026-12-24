package dev.physicssaber.gametest;

import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.core.fragment.FragmentShape;
import dev.physicssaber.core.geometry.TestShapes;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.entity.FragmentEntity;
import net.minecraft.gametest.framework.GameTest;
import net.minecraft.gametest.framework.GameTestHelper;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.entity.item.ItemEntity;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.Item;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.Items;
import net.minecraft.world.level.GameType;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.Vec3;
import net.neoforged.neoforge.gametest.GameTestHolder;
import net.neoforged.neoforge.gametest.PrefixGameTestTemplate;

import java.util.Map;

/**
 * Breaking fragments into items: mining with tools and drops on lifetime expiry. Each test uses its
 * own block type, because unpaid fractions of a block are banked per block state for the whole level.
 */
@GameTestHolder(PhysicsSaber.MOD_ID)
@PrefixGameTestTemplate(false)
public final class MiningGameTests {
    private static final String FLOOR = "lab_floor";

    private MiningGameTests() {}

    @GameTest(template = FLOOR, timeoutTicks = 40)
    public static void ironPickaxeMinesAStoneBlockInTwoHits(GameTestHelper h) {
        ServerLevel level = h.getLevel();
        FragmentEntity f = spawn(h, Blocks.STONE.defaultBlockState(), 1.0, new Vec3(2.5, 3.5, 2.5), 0);
        Player player = miner(h, Items.IRON_PICKAXE);
        ItemStack pick = player.getMainHandItem();
        h.assertTrue(f.mineHit(level, player, 1.0), "a pickaxe hit mines");
        h.assertTrue(!f.isRemoved(), "one hit is not enough");
        h.assertTrue(Math.abs(f.miningProgress() - 2.0 / 3.0) < 1e-6, "dig speed 6 of the 9 needed: " + f.miningProgress());
        h.assertTrue(f.crackStage() == 6, "crack overlay stage follows the progress: " + f.crackStage());
        f.mineHit(level, player, 1.0);
        h.assertTrue(f.isRemoved(), "broken on the second hit");
        h.assertTrue(count(h, Items.COBBLESTONE) == 1, "drops one cobblestone, got " + count(h, Items.COBBLESTONE));
        h.assertTrue(pick.getDamageValue() == 1, "the pickaxe wears like mining a block");
        h.succeed();
    }

    @GameTest(template = FLOOR, timeoutTicks = 40)
    public static void halfBlocksAddUpToOneDrop(GameTestHelper h) {
        ServerLevel level = h.getLevel();
        Player player = miner(h, Items.DIAMOND_PICKAXE);
        BlockState andesite = Blocks.ANDESITE.defaultBlockState();
        FragmentEntity a = spawn(h, andesite, 0.5, new Vec3(1.5, 3.5, 2.5), 0);
        FragmentEntity b = spawn(h, andesite, 0.5, new Vec3(3.5, 3.5, 2.5), 0);
        while (!a.isRemoved()) a.mineHit(level, player, 1.0);
        h.assertTrue(count(h, Items.ANDESITE) == 0, "half a block is not a block");
        while (!b.isRemoved()) b.mineHit(level, player, 1.0);
        h.assertTrue(count(h, Items.ANDESITE) == 1, "two halves make one, got " + count(h, Items.ANDESITE));
        h.succeed();
    }

    @GameTest(template = FLOOR, timeoutTicks = 40)
    public static void wrongToolIsSlowAndNeedsTheRightTierToDrop(GameTestHelper h) {
        ServerLevel level = h.getLevel();
        Player hand = miner(h, Items.AIR);
        FragmentEntity f = spawn(h, Blocks.DEEPSLATE.defaultBlockState(), 1.0, new Vec3(2.5, 3.5, 2.5), 0);
        f.mineHit(level, hand, 1.0);
        double byHand = f.miningProgress();
        FragmentEntity g = spawn(h, Blocks.DEEPSLATE.defaultBlockState(), 1.0, new Vec3(2.5, 3.5, 3.5), 0);
        g.mineHit(level, miner(h, Items.WOODEN_PICKAXE), 1.0);
        h.assertTrue(byHand > 0 && byHand * 3 < g.miningProgress(), "a bare hand is much slower than a pickaxe");
        int hits = 1;
        while (!f.isRemoved() && hits < 1000) { f.mineHit(level, hand, 1.0); hits++; }
        h.assertTrue(f.isRemoved(), "a hand still breaks it eventually");
        h.assertTrue(count(h, Items.COBBLED_DEEPSLATE) == 0, "but deepslate needs a pickaxe to drop anything");
        h.succeed();
    }

    @GameTest(template = FLOOR, timeoutTicks = 60)
    public static void expiredFragmentsDropTheirBlocks(GameTestHelper h) {
        FragmentEntity f = spawn(h, Blocks.OAK_PLANKS.defaultBlockState(), 1.0, new Vec3(2.5, 3.5, 2.5), 10);
        h.runAtTickTime(25, () -> {
            h.assertTrue(f.isRemoved(), "lifetime ran out");
            h.assertTrue(count(h, Items.OAK_PLANKS) == 1, "and it left its plank behind, got " + count(h, Items.OAK_PLANKS));
            h.succeed();
        });
    }

    @GameTest(template = FLOOR, timeoutTicks = 40)
    public static void creativeBreaksInstantlyWithoutDrops(GameTestHelper h) {
        ServerLevel level = h.getLevel();
        Player player = h.makeMockPlayer(GameType.CREATIVE);
        player.getAbilities().instabuild = true;
        FragmentEntity f = spawn(h, Blocks.SANDSTONE.defaultBlockState(), 1.0, new Vec3(2.5, 3.5, 2.5), 0);
        f.mineHit(level, player, 1.0);
        h.assertTrue(f.isRemoved(), "one hit in creative");
        h.assertTrue(count(h, Items.SANDSTONE) == 0, "creative mining drops nothing");
        h.succeed();
    }

    // ------------------------------------------------------------------ helpers

    /**
     * A cube fragment of the given volume at a helper-relative position. Without a lifetime it is a
     * static (floating, never-moving) piece; with one it is ordinary falling debris.
     */
    private static FragmentEntity spawn(GameTestHelper h, BlockState state, double volume, Vec3 rel, int lifetime) {
        ServerLevel level = h.getLevel();
        FragmentShape shape = FragmentShape.fromMesh(TestShapes.cube(Math.cbrt(volume)), null);
        Vec3 p = h.absoluteVec(rel);
        Vector3 at = new Vector3(p.x, p.y, p.z);
        FragmentEntity f = lifetime > 0
                ? FragmentEntity.create(level, shape, state, at, Quaternion.IDENTITY, Vector3.ZERO, Vector3.ZERO, Map.of(), lifetime)
                : FragmentEntity.create(level, shape, new BlockState[]{state}, true, new long[0], at, Quaternion.IDENTITY,
                        Vector3.ZERO, Vector3.ZERO, Map.of(), 0);
        level.addFreshEntity(f);
        return f;
    }

    private static Player miner(GameTestHelper h, Item tool) {
        Player p = h.makeMockPlayer(GameType.SURVIVAL);
        p.setItemInHand(net.minecraft.world.InteractionHand.MAIN_HAND, new ItemStack(tool));
        p.setOnGround(true); // dig speed is cut to a fifth in the air
        return p;
    }

    private static int count(GameTestHelper h, Item item) {
        int n = 0;
        for (ItemEntity e : h.getLevel().getEntitiesOfClass(ItemEntity.class, h.getBounds())) if (e.getItem().is(item)) n += e.getItem().getCount();
        return n;
    }
}
