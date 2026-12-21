package dev.physicssaber.client.fx;

import com.mojang.math.Axis;
import dev.physicssaber.client.ClientConfig;
import dev.physicssaber.core.fx.FxTiming;
import net.minecraft.client.DeltaTracker;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphics;

import java.util.Random;

/**
 * Screen-space impact frame: for a beat after a nearby, visible cut the whole frame darkens and is
 * slashed by thin red streaks radiating from the impact, with one long white-cored streak along the
 * cut. It is held at full strength for about a tick, then fades over two more (~150 ms in total).
 *
 * <p>Registered as a GUI layer above everything else, so it also shows with the HUD hidden. It flashes,
 * so it can be turned off on its own with {@code screenImpactFrame} in the client config.
 */
public final class ImpactFrameOverlay {
    /** Cuts farther away than this do not get a screen frame; the frame weakens with distance. */
    private static final double MAX_DISTANCE = 40;
    private static final int STREAKS = 22;

    private ImpactFrameOverlay() {}

    public static void render(GuiGraphics gg, DeltaTracker delta) {
        if (!ClientConfig.screenImpactFrame() || CutFxManager.active().isEmpty()) return;
        double now = CutFxManager.now(delta.getGameTimeDeltaPartialTick(false));
        int w = gg.guiWidth(), h = gg.guiHeight();
        float diag = (float) Math.hypot(w, h);
        float guiScale = (float) Minecraft.getInstance().getWindow().getGuiScale();

        // One impact frame at a time: the strongest (nearest, freshest) impact gets it.
        float strongest = 0;
        CutFxManager.Effect best = null;
        for (CutFxManager.Effect fx : CutFxManager.active()) {
            float s = strength(fx, now);
            if (s > strongest) { strongest = s; best = fx; }
        }
        if (best == null || strongest <= 0.01f) return;
        // High-contrast dark frame.
        gg.fill(0, 0, w, h, argb(0.42f * strongest, 0, 0, 0));

        {
            CutFxManager.Effect fx = best;
            float s = strongest;
            float sx = (fx.ndcX * 0.5f + 0.5f) * w, sy = (0.5f - fx.ndcY * 0.5f) * h;
            Random rnd = new Random(fx.seed);
            gg.pose().pushPose();
            gg.pose().translate(sx, sy, 0);
            // Work in real pixels so the strokes stay hairline-thin at any GUI scale.
            float px = 1f / guiScale;
            gg.pose().scale(px, px, 1);
            float diagPx = diag * guiScale;
            for (int i = 0; i < STREAKS; i++) {
                float angle = (float) (rnd.nextDouble() * Math.PI * 2);
                float start = (30 + rnd.nextFloat() * 70) * guiScale / 2;
                float length = diagPx * (0.2f + rnd.nextFloat() * 0.7f);
                int half = 1 + rnd.nextInt(2);
                gg.pose().pushPose();
                gg.pose().mulPose(Axis.ZP.rotation(angle));
                gg.fill((int) start, -half, (int) (start + length), half, argb(0.7f * s, 255, 20, 30));
                gg.pose().popPose();
            }
            // The cut itself, across the whole screen: screen y points down, so negate the angle.
            gg.pose().mulPose(Axis.ZP.rotation(-fx.screenAngle));
            gg.fill((int) -diagPx, -4, (int) diagPx, 4, argb(0.85f * s, 255, 20, 30));
            gg.fill((int) -diagPx, -1, (int) diagPx, 1, argb(s, 255, 255, 255));
            gg.pose().popPose();
        }
    }

    private static float strength(CutFxManager.Effect fx, double now) {
        if (fx.secondary || !fx.onScreen || fx.distance > MAX_DISTANCE) return 0;
        double fade = FxTiming.screenFade(fx.age(now));
        double near = Math.max(0.3, Math.min(1, 1.4 - fx.distance / 30));
        return (float) (fade * near);
    }

    private static int argb(float a, int r, int g, int b) {
        int ai = Math.max(0, Math.min(255, Math.round(a * 255)));
        return ai << 24 | r << 16 | g << 8 | b;
    }
}
