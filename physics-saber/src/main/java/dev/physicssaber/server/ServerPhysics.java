package dev.physicssaber.server;

import dev.physicssaber.core.geometry.SurfaceIds;
import dev.physicssaber.config.SaberConfig;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.core.physics.PhysicsSettings;
import dev.physicssaber.core.physics.PhysicsWorld;
import dev.physicssaber.core.physics.RigidBody;
import dev.physicssaber.entity.FragmentEntity;
import net.minecraft.server.level.ServerLevel;
import net.neoforged.neoforge.event.server.ServerStoppedEvent;
import net.neoforged.neoforge.event.tick.LevelTickEvent;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.WeakHashMap;

/**
 * Server-authoritative physics: one {@link PhysicsWorld} per server level, stepped once per level
 * tick (after entities have ticked). Bodies are owned by {@link FragmentEntity} instances.
 */
public final class ServerPhysics {
    public static final double TICK_SECONDS = 0.05;
    private static final Map<ServerLevel, ServerPhysics> INSTANCES = new WeakHashMap<>();

    private final ServerLevel level;
    private final PhysicsWorld world;
    private final Map<RigidBody, FragmentEntity> owners = new LinkedHashMap<>();
    private int nextCutSerial;
    /** Fractions of a block not yet paid out as drops, per block state (see {@link #claimDrops}). */
    private final Map<net.minecraft.world.level.block.state.BlockState, Double> dropCredit = new java.util.HashMap<>();

    private ServerPhysics(ServerLevel level) {
        this.level = level;
        this.world = new PhysicsWorld(new PhysicsSettings(), new LevelStaticWorld(level));
    }

    public static ServerPhysics get(ServerLevel level) {
        return INSTANCES.computeIfAbsent(level, ServerPhysics::new);
    }

    public void add(FragmentEntity entity, RigidBody body) {
        world.addBody(body);
        owners.put(body, entity);
    }

    public void remove(FragmentEntity entity, RigidBody body) {
        world.removeBody(body);
        owners.remove(body);
    }

    public int bodyCount() { return owners.size(); }

    public int awakeCount() {
        int n = 0;
        for (RigidBody b : owners.keySet()) if (!b.isSleeping()) n++;
        return n;
    }

    public List<FragmentEntity> fragments() { return new ArrayList<>(owners.values()); }

    /** Unique id for a new cut, used to key the thermal state of its exposed surfaces. */
    public int nextCutSerial() { int s = nextCutSerial; nextCutSerial = SurfaceIds.nextSerial(s); return s; }

    public PhysicsWorld world() { return world; }

    /**
     * Credits {@code volume} cubic blocks of {@code state} broken off as fragments and returns the drops
     * for every whole block now owed. Fractions carry over between fragments of the same state in this
     * level, so cutting a block into pieces never creates extra drops and none are lost (apart from what
     * is left over when the server stops).
     *
     * @return the loot of {@code n} blocks of {@code state}, rolled with {@code tool} (may be empty)
     */
    public java.util.List<net.minecraft.world.item.ItemStack> claimDrops(net.minecraft.world.level.block.state.BlockState state,
            double volume, net.minecraft.core.BlockPos pos, @org.jetbrains.annotations.Nullable net.minecraft.world.entity.Entity breaker,
            net.minecraft.world.item.ItemStack tool, int[] blocksOut) {
        double credit = dropCredit.getOrDefault(state, 0.0) + Math.max(0, volume);
        int whole = (int) Math.floor(credit + 1e-6);
        dropCredit.put(state, Math.max(0, credit - whole));
        if (blocksOut != null) blocksOut[0] = whole;
        java.util.List<net.minecraft.world.item.ItemStack> out = new java.util.ArrayList<>();
        for (int i = 0; i < whole; i++) out.addAll(net.minecraft.world.level.block.Block.getDrops(state, level, pos, null, breaker, tool));
        return out;
    }

    private void tick() {
        if (owners.isEmpty()) return;
        PhysicsSettings s = world.settings();
        s.gravity = new Vector3(0, -SaberConfig.GRAVITY.get(), 0);
        s.substeps = SaberConfig.SUBSTEPS.get();
        s.velocityIterations = SaberConfig.SOLVER_ITERATIONS.get();
        // Physics runs in game time (1/20 s per tick), like thermal decay and lifetimes.
        world.step(TICK_SECONDS);
        for (FragmentEntity e : new ArrayList<>(owners.values())) e.syncFromBody();
    }

    public static void onLevelTick(LevelTickEvent.Post event) {
        if (event.getLevel() instanceof ServerLevel serverLevel && serverLevel.tickRateManager().runsNormally()) {
            ServerPhysics p = INSTANCES.get(serverLevel);
            if (p != null) p.tick();
        }
    }

    public static void onServerStopped(ServerStoppedEvent event) {
        INSTANCES.clear();
    }
}
