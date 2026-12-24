package dev.physicssaber.server.saber;

import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.config.SaberConfig;
import dev.physicssaber.core.blade.BladeSwing;
import dev.physicssaber.core.collision.Aabb;
import dev.physicssaber.core.fragment.FragmentShape;
import dev.physicssaber.core.geometry.Plane;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.core.structure.StructureCut;
import dev.physicssaber.core.structure.StructureSlicer;
import dev.physicssaber.core.visibility.Visibility;
import dev.physicssaber.entity.FragmentEntity;
import dev.physicssaber.item.LightsaberItem;
import dev.physicssaber.network.SaberSwingPayload;
import dev.physicssaber.server.CutFx;
import dev.physicssaber.server.ServerPhysics;
import dev.physicssaber.server.structure.LevelBlockSource;
import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.level.block.Block;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.Vec3;
import net.neoforged.neoforge.network.handling.IPayloadContext;
import org.jetbrains.annotations.Nullable;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Server side of a lightsaber swing: validates it, works out what the blade can reach and cuts it.
 * <p>
 * The blade is a fan in the cut plane (see {@link BladeSwing}). Only geometry the blade is exposed to
 * is cut (see {@link Visibility}): the first solid run along its rays, at most the configured depth
 * below the surface it meets, and never past an obstacle. Two kinds of geometry are cut:
 * <ol>
 *   <li><b>fragments</b> reached first by any blade ray are cut whole by the existing {@code Cutter};</li>
 *   <li><b>structures</b>: the blocks around the swing are turned into unified geometry and cut as one
 *       ({@link StructureSlicer}). Pieces that come loose become rigid bodies (one per connected piece,
 *       however many blocks it spans); their blocks are removed, and the anchored remainders of those
 *       blocks become static fragments. Blocks the cut does not free stay exactly as they are.</li>
 * </ol>
 */
public final class SaberCutService {
    /** Spacing of the visibility rays at full reach, in blocks. */
    public static final double RAY_SPACING = 0.05;

    private SaberCutService() {}

    /**
     * What a structure cut did.
     *
     * @param outcome       what the plane did to the structure
     * @param removedBlocks blocks removed from the world
     * @param free          new moving fragments (one per loose piece)
     * @param stubs         new static fragments (anchored remainders of removed blocks)
     * @param note          why nothing was applied, when a limit stopped it; null otherwise
     */
    public record StructureReport(StructureCut.Outcome outcome, int removedBlocks, List<FragmentEntity> free,
                                  List<FragmentEntity> stubs, @Nullable String note) {
        static StructureReport none(StructureCut.Outcome outcome, @Nullable String note) {
            return new StructureReport(outcome, 0, List.of(), List.of(), note);
        }
    }

    /** What one swing did. */
    public record Report(BladeSwing swing, int fragmentsCut, List<FragmentEntity> pieces, StructureReport structure) {
        public int piecesCreated() { return pieces.size(); }

        public boolean cutAnything() {
            return fragmentsCut > 0 || structure.outcome() == StructureCut.Outcome.SEPARATED
                    || structure.outcome() == StructureCut.Outcome.NO_SEPARATION;
        }
    }

    /** Network entry point: the client says how the blade moved on screen; the server does the rest. */
    public static void handleSwing(SaberSwingPayload payload, IPayloadContext context) {
        if (!(context.player() instanceof ServerPlayer player)) return;
        if (player.isSpectator() || !player.isAlive() || !LightsaberItem.isHeldBy(player)) return;
        float angle = payload.screenAngle();
        if (!Float.isFinite(angle)) return;
        var item = player.getMainHandItem().getItem();
        if (player.getCooldowns().isOnCooldown(item)) return;
        int cooldown = SaberConfig.SWING_COOLDOWN.get();
        if (cooldown > 0) player.getCooldowns().addCooldown(item, cooldown);
        ServerLevel level = player.serverLevel();
        Vec3 eye = player.getEyePosition(), look = player.getLookAngle();
        level.playSound(null, eye.x, eye.y, eye.z, SoundEvents.PLAYER_ATTACK_SWEEP, SoundSource.PLAYERS, 0.9f, 1.6f);
        // Adventure mode and spawn protection: no world edits, fragments only.
        boolean mayEditWorld = player.mayBuild() && SaberConfig.CUT_WORLD.get()
                && !level.getServer().isUnderSpawnProtection(level, player.blockPosition(), player);
        Report r = swing(level, new Vector3(eye.x, eye.y, eye.z), new Vector3(look.x, look.y, look.z), angle, mayEditWorld);
        if (r.cutAnything()) {
            level.playSound(null, eye.x + look.x * 2, eye.y + look.y * 2, eye.z + look.z * 2,
                    SoundEvents.FIRECHARGE_USE, SoundSource.PLAYERS, 0.5f, 1.8f);
        }
    }

    /** A swing that also cuts world structures if the config allows it. */
    public static Report swing(ServerLevel level, Vector3 eye, Vector3 look, double screenAngle) {
        return swing(level, eye, look, screenAngle, SaberConfig.CUT_WORLD.get());
    }

    /** Performs a swing from {@code eye} looking along {@code look}; the blade travels at {@code screenAngle} on screen. */
    public static Report swing(ServerLevel level, Vector3 eye, Vector3 look, double screenAngle, boolean cutWorld) {
        BladeSwing swing = BladeSwing.fromScreenAngle(eye, look, screenAngle,
                SaberConfig.BLADE_REACH.get(), Math.toRadians(SaberConfig.BLADE_HALF_ARC.get()));
        ServerPhysics physics = ServerPhysics.get(level);
        LevelBlockSource blocks = new LevelBlockSource(level, physics.fragments());
        WorldRaySolids solids = new WorldRaySolids(blocks, nearbyFragments(physics, swing));

        // 1. Fragments the blade reaches first along any of its rays.
        Set<FragmentEntity> targets = new LinkedHashSet<>();
        for (Vector3 dir : swing.fan(RAY_SPACING)) {
            Visibility.Run run = Visibility.firstRun(solids, eye, dir, swing.reach());
            if (run == null) continue;
            for (Object o : run.members()) if (o instanceof FragmentEntity f) targets.add(f);
        }

        int serial = physics.nextCutSerial();
        int max = SaberConfig.MAX_FRAGMENTS_PER_LEVEL.get();
        int cut = 0;
        List<FragmentEntity> pieces = new ArrayList<>();
        for (FragmentEntity f : targets) {
            if (physics.bodyCount() >= max) break;
            List<FragmentEntity> created = f.cut(swing.plane(), serial);
            if (created.isEmpty()) continue;
            cut++;
            pieces.addAll(created);
            CutFx.emit(level, swing.plane(), serial, created, swing.travel());
        }

        // 2. Structures.
        StructureReport structure = cutWorld ? cutStructure(level, swing, serial, physics)
                : StructureReport.none(StructureCut.Outcome.MISSED, "world cutting disabled");
        if (cut > 0 || !structure.free().isEmpty()) {
            PhysicsSaber.LOGGER.debug("Saber swing: {} fragment(s) -> {} piece(s); structure {} ({} blocks removed, {} free, {} stubs)",
                    cut, pieces.size(), structure.outcome(), structure.removedBlocks(), structure.free().size(), structure.stubs().size());
        }
        return new Report(swing, cut, pieces, structure);
    }

    private static List<FragmentEntity> nearbyFragments(ServerPhysics physics, BladeSwing swing) {
        List<FragmentEntity> nearby = new ArrayList<>();
        for (FragmentEntity f : physics.fragments()) {
            Vec3 p = f.position();
            if (new Vector3(p.x, p.y, p.z).distance(swing.eye()) <= swing.reach() + f.boundingRadius()) nearby.add(f);
        }
        return nearby;
    }

    /**
     * Cuts the structures around the swing and applies the result to the world. Fragments (including
     * the pieces just cut) take part as occluders, and anchored stubs as anchors.
     */
    public static StructureReport cutStructure(ServerLevel level, BladeSwing swing, int serial, ServerPhysics physics) {
        LevelBlockSource blocks = new LevelBlockSource(level, physics.fragments());
        WorldRaySolids fragmentSolids = new WorldRaySolids(null, nearbyFragments(physics, swing));
        StructureSlicer.Settings settings = new StructureSlicer.Settings(SaberConfig.CUT_DEPTH.get(),
                SaberConfig.STRUCTURE_MARGIN.get(), SaberConfig.MAX_STRUCTURE_CELLS.get(), SaberConfig.MAX_FREE_BLOCKS.get());
        StructureSlicer.Result result = StructureSlicer.slice(blocks, swing, settings, fragmentSolids, serial);
        if (result.status() == StructureSlicer.Status.REGION_TOO_COMPLEX) {
            return StructureReport.none(StructureCut.Outcome.MISSED, "region too complex (maxStructureCells)");
        }
        if (result.outcome() != StructureCut.Outcome.SEPARATED) {
            String note = result.cut() != null && result.cut().oversizedPieces() > 0 ? "piece larger than maxFreeBlocks" : null;
            return StructureReport.none(result.outcome(), note);
        }
        int newBodies = result.free().size() + result.statics().size();
        if (physics.bodyCount() + newBodies > SaberConfig.MAX_FRAGMENTS_PER_LEVEL.get()) {
            return StructureReport.none(StructureCut.Outcome.NO_SEPARATION, "fragment limit (maxFragmentsPerLevel)");
        }

        // Resolve every piece's materials before the world changes.
        List<BlockState[]> freePalettes = new ArrayList<>(), stubPalettes = new ArrayList<>();
        for (StructureSlicer.Piece p : result.free()) freePalettes.add(states(p.palette()));
        for (StructureSlicer.Piece p : result.statics()) stubPalettes.add(states(p.palette()));

        // Remove the blocks first, so the new bodies never collide with the blocks they replace.
        int[] removed = result.removedBlocks();
        BlockPos.MutableBlockPos pos = new BlockPos.MutableBlockPos();
        double minX = Double.POSITIVE_INFINITY, minY = minX, minZ = minX, maxX = -minX, maxY = -minX, maxZ = -minX;
        for (int i = 0; i < removed.length; i += 3) {
            pos.set(removed[i], removed[i + 1], removed[i + 2]);
            level.setBlock(pos, Blocks.AIR.defaultBlockState(), Block.UPDATE_ALL);
            minX = Math.min(minX, removed[i]); minY = Math.min(minY, removed[i + 1]); minZ = Math.min(minZ, removed[i + 2]);
            maxX = Math.max(maxX, removed[i] + 1); maxY = Math.max(maxY, removed[i + 1] + 1); maxZ = Math.max(maxZ, removed[i + 2] + 1);
        }
        physics.world().wakeBodiesIn(new Aabb(minX, minY, minZ, maxX, maxY, maxZ).inflate(1));

        Map<Integer, Long> cutTimes = Map.of(serial, level.getGameTime());
        Plane plane = swing.plane();
        double separation = SaberConfig.SEPARATION_SPEED.get();
        var policy = SaberConfig.lifetimePolicy();
        List<FragmentEntity> free = new ArrayList<>(), stubs = new ArrayList<>();
        for (int i = 0; i < result.free().size(); i++) {
            StructureSlicer.Piece p = result.free().get(i);
            Vector3[] centroid = new Vector3[1];
            FragmentShape shape = FragmentShape.fromMesh(p.mesh(), centroid);
            Vector3 position = p.origin().add(centroid[0]);
            // Pieces drift apart off the cut, like cut fragments do.
            double side = Math.signum(plane.signedDistance(position));
            Vector3 v = plane.normal().scale(separation * 0.5 * (side == 0 ? 1 : side));
            FragmentEntity e = FragmentEntity.create(level, shape, freePalettes.get(i), false, new long[0], position,
                    Quaternion.IDENTITY, v, Vector3.ZERO, cutTimes, policy.lifetimeTicks(shape.volume()));
            e.setMaterialVolumes(p.materialVolumes());
            level.addFreshEntity(e);
            free.add(e);
        }
        for (int i = 0; i < result.statics().size(); i++) {
            StructureSlicer.Piece p = result.statics().get(i);
            Vector3[] centroid = new Vector3[1];
            FragmentShape shape = FragmentShape.fromMesh(p.mesh(), centroid);
            long[] occupied = new long[p.blockCount()];
            for (int b = 0; b < occupied.length; b++) occupied[b] = BlockPos.asLong(p.blocks()[b * 3], p.blocks()[b * 3 + 1], p.blocks()[b * 3 + 2]);
            FragmentEntity e = FragmentEntity.create(level, shape, stubPalettes.get(i), true, occupied, p.origin().add(centroid[0]),
                    Quaternion.IDENTITY, Vector3.ZERO, Vector3.ZERO, cutTimes, 0);
            e.setMaterialVolumes(p.materialVolumes());
            level.addFreshEntity(e);
            stubs.add(e);
        }
        List<FragmentEntity> all = new ArrayList<>(free);
        all.addAll(stubs);
        CutFx.emit(level, plane, serial, all, swing.travel());
        return new StructureReport(StructureCut.Outcome.SEPARATED, removed.length / 3, free, stubs, null);
    }

    private static BlockState[] states(int[] ids) {
        BlockState[] out = new BlockState[ids.length];
        for (int i = 0; i < ids.length; i++) out[i] = Block.stateById(ids[i]);
        return out;
    }
}
