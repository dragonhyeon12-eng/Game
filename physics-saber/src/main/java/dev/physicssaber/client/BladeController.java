package dev.physicssaber.client;

import dev.physicssaber.core.blade.BladeSwing;
import dev.physicssaber.item.LightsaberItem;
import dev.physicssaber.network.SaberSwingPayload;
import net.minecraft.client.Minecraft;
import net.minecraft.client.player.LocalPlayer;
import net.minecraft.world.entity.LivingEntity;
import net.minecraft.world.phys.EntityHitResult;
import net.minecraft.world.phys.HitResult;
import net.neoforged.neoforge.client.event.ClientTickEvent;
import net.neoforged.neoforge.client.event.InputEvent;
import net.neoforged.neoforge.network.PacketDistributor;

/**
 * Client half of the blade controller: turns an attack-key press with the lightsaber into a swing.
 * <p>
 * The swing's direction on screen comes from how the view moved over the last few ticks. Moving the
 * mouse while clicking draws the cut in that direction: a sideways flick cuts horizontally, an upward
 * one vertically, and anything in between diagonally. Without noticeable motion, swings alternate
 * between the two diagonals, so repeated still clicks cross each other.
 * <p>
 * Vanilla block breaking is suppressed while the saber is held. Living entities under the crosshair
 * still take an ordinary melee hit. The server decides what is actually cut.
 */
public final class BladeController {
    /** View motion (degrees) below which a swing uses the alternating stance instead. */
    public static final double MIN_MOTION_DEGREES = 1.5;
    private static final int HISTORY = 4;
    private static final double STANCE_ANGLE = Math.toRadians(35);

    private static final float[] yawHistory = new float[HISTORY];
    private static final float[] pitchHistory = new float[HISTORY];
    private static int samples;
    private static boolean nextStanceRising;

    private BladeController() {}

    public static void onClientTick(ClientTickEvent.Post event) {
        LocalPlayer player = Minecraft.getInstance().player;
        if (player == null) { samples = 0; return; }
        System.arraycopy(yawHistory, 0, yawHistory, 1, HISTORY - 1);
        System.arraycopy(pitchHistory, 0, pitchHistory, 1, HISTORY - 1);
        yawHistory[0] = player.getYRot();
        pitchHistory[0] = player.getXRot();
        samples = Math.min(HISTORY, samples + 1);
    }

    public static void onInteraction(InputEvent.InteractionKeyMappingTriggered event) {
        if (!event.isAttack()) return;
        Minecraft mc = Minecraft.getInstance();
        LocalPlayer player = mc.player;
        if (player == null || !LightsaberItem.isHeldBy(player)) return;
        HitResult hit = mc.hitResult;
        if (hit != null && hit.getType() == HitResult.Type.ENTITY && ((EntityHitResult) hit).getEntity() instanceof LivingEntity) {
            return; // an ordinary melee hit
        }
        event.setCanceled(true); // no block breaking, no vanilla attack
        event.setSwingHand(true);
        if (player.getCooldowns().isOnCooldown(player.getMainHandItem().getItem())) return;
        PacketDistributor.sendToServer(new SaberSwingPayload((float) swingAngle(player)));
    }

    /** On-screen swing direction (radians, counter-clockwise from screen-right). */
    static double swingAngle(LocalPlayer player) {
        if (samples > 0) {
            int oldest = samples - 1;
            double dYaw = wrapDegrees(player.getYRot() - yawHistory[oldest]);
            double dPitch = player.getXRot() - pitchHistory[oldest];
            double a = BladeSwing.screenAngleOfMotion(dYaw, dPitch, MIN_MOTION_DEGREES);
            if (!Double.isNaN(a)) return a;
        }
        nextStanceRising = !nextStanceRising;
        return nextStanceRising ? STANCE_ANGLE : Math.PI - STANCE_ANGLE;
    }

    private static double wrapDegrees(double d) {
        d %= 360;
        if (d >= 180) d -= 360;
        if (d < -180) d += 360;
        return d;
    }
}
