package dev.physicssaber.client;

import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.entity.FragmentEntity;
import dev.physicssaber.lab.LabAutopilot;
import net.minecraft.client.Minecraft;
import net.minecraft.client.Screenshot;
import net.minecraft.world.entity.Entity;
import net.neoforged.neoforge.client.event.ClientTickEvent;
import net.neoforged.neoforge.common.NeoForge;

/**
 * Development-only: after the autopilot's scene has been cut, captures screenshots at fixed
 * delays after the first cut (fresh glow, cooling, cold) and then closes the game.
 */
public final class ClientAutopilot {
    private static final int[] SHOT_DELAYS = parseShots(System.getProperty("physicssaber.autopilot.shots", "6,30,70,150"));

    private static int[] parseShots(String spec) {
        return java.util.Arrays.stream(spec.split(",")).map(String::trim).filter(t -> !t.isEmpty()).mapToInt(Integer::parseInt).toArray();
    }
    private static long firstCut = -1;
    private static int shot;
    private static int idle;

    private ClientAutopilot() {}

    public static void registerIfEnabled() {
        if (!Boolean.getBoolean(LabAutopilot.PROPERTY)) return;
        NeoForge.EVENT_BUS.addListener((ClientTickEvent.Post e) -> tick());
    }

    private static void tick() {
        Minecraft mc = Minecraft.getInstance();
        if (mc.level == null || mc.player == null) return;
        mc.options.hideGui = true;
        if (firstCut < 0) {
            for (Entity en : mc.level.entitiesForRendering()) {
                if (en instanceof FragmentEntity f && !f.cutTimes().isEmpty()) {
                    firstCut = f.cutTimes().values().stream().min(Long::compare).orElseThrow();
                    PhysicsSaber.LOGGER.info("Autopilot saw first cut at game time {}", firstCut);
                }
            }
            if (++idle > 20 * 120) mc.stop(); // safety net
            return;
        }
        long now = mc.level.getGameTime();
        if (shot < SHOT_DELAYS.length && now >= firstCut + SHOT_DELAYS[shot]) {
            String name = String.format("physicssaber_%s%02d_t%.1fs.png", System.getProperty("physicssaber.autopilot.tag", ""), shot, SHOT_DELAYS[shot] / 20.0);
            Screenshot.grab(mc.gameDirectory, name, mc.getMainRenderTarget(), msg -> PhysicsSaber.LOGGER.info("Autopilot screenshot: {}", msg.getString()));
            shot++;
        } else if (shot >= SHOT_DELAYS.length && now >= firstCut + SHOT_DELAYS[SHOT_DELAYS.length - 1] + 10) {
            PhysicsSaber.LOGGER.info("Autopilot finished, stopping client");
            mc.stop();
        }
    }
}
