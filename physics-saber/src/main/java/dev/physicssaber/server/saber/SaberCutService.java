package dev.physicssaber.server.saber;

import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.config.SaberConfig;
import dev.physicssaber.core.blade.BladeSwing;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.core.visibility.Visibility;
import dev.physicssaber.entity.FragmentEntity;
import dev.physicssaber.item.LightsaberItem;
import dev.physicssaber.network.SaberSwingPayload;
import dev.physicssaber.server.CutFx;
import dev.physicssaber.server.ServerPhysics;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.phys.Vec3;
import net.neoforged.neoforge.network.handling.IPayloadContext;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

/**
 * Server side of a lightsaber swing: validates it, works out what the blade can reach and cuts it.
 * <p>
 * The blade is a fan in the cut plane (see {@link BladeSwing}). Only geometry in the <b>first solid
 * run</b> along the blade's rays is cut (see {@link Visibility}), so whatever stands behind the first
 * visible surface keeps its geometry.
 */
public final class SaberCutService {
    /** Spacing of the visibility rays at full reach, in blocks. */
    public static final double RAY_SPACING = 0.05;

    private SaberCutService() {}

    /** What one swing did. */
    public record Report(BladeSwing swing, int fragmentsCut, List<FragmentEntity> pieces) {
        public int piecesCreated() { return pieces.size(); }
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
        Report r = swing(level, new Vector3(eye.x, eye.y, eye.z), new Vector3(look.x, look.y, look.z), angle);
        if (r.fragmentsCut() > 0) {
            level.playSound(null, eye.x + look.x * 2, eye.y + look.y * 2, eye.z + look.z * 2,
                    SoundEvents.FIRECHARGE_USE, SoundSource.PLAYERS, 0.5f, 1.8f);
        }
    }

    /** Performs a swing from {@code eye} looking along {@code look}; the blade travels at {@code screenAngle} on screen. */
    public static Report swing(ServerLevel level, Vector3 eye, Vector3 look, double screenAngle) {
        BladeSwing swing = BladeSwing.fromScreenAngle(eye, look, screenAngle,
                SaberConfig.BLADE_REACH.get(), Math.toRadians(SaberConfig.BLADE_HALF_ARC.get()));
        ServerPhysics physics = ServerPhysics.get(level);
        List<FragmentEntity> nearby = new ArrayList<>();
        for (FragmentEntity f : physics.fragments()) {
            Vec3 p = f.position();
            if (new Vector3(p.x, p.y, p.z).distance(eye) <= swing.reach() + f.boundingRadius()) nearby.add(f);
        }
        WorldRaySolids solids = new WorldRaySolids(level, nearby);

        // Fragments the blade reaches first along any of its rays.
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
        if (cut > 0) PhysicsSaber.LOGGER.debug("Saber swing cut {} fragment(s) into {} piece(s)", cut, pieces.size());
        return new Report(swing, cut, pieces);
    }
}
