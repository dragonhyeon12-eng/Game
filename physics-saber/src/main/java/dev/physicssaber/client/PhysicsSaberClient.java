package dev.physicssaber.client;

import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.client.fx.CutFxManager;
import dev.physicssaber.client.fx.ImpactFrameOverlay;
import dev.physicssaber.registry.ModEntities;
import net.minecraft.resources.ResourceLocation;
import net.neoforged.api.distmarker.Dist;
import net.neoforged.bus.api.IEventBus;
import net.neoforged.fml.ModContainer;
import net.neoforged.fml.common.Mod;
import net.neoforged.fml.config.ModConfig;
import net.neoforged.neoforge.client.event.EntityRenderersEvent;
import net.neoforged.neoforge.client.event.RegisterGuiLayersEvent;
import net.neoforged.neoforge.common.NeoForge;

/** Client entrypoint; never loaded on dedicated servers. */
@Mod(value = PhysicsSaber.MOD_ID, dist = Dist.CLIENT)
public final class PhysicsSaberClient {
    public PhysicsSaberClient(IEventBus modBus, ModContainer container) {
        container.registerConfig(ModConfig.Type.CLIENT, ClientConfig.SPEC);
        modBus.addListener((EntityRenderersEvent.RegisterRenderers e) -> {
            e.registerEntityRenderer(ModEntities.FRAGMENT.get(), FragmentRenderer::new);
            e.registerEntityRenderer(ModEntities.PERSISTENT_FRAGMENT.get(), FragmentRenderer::new);
        });
        NeoForge.EVENT_BUS.addListener(DynamicLights::onClientTick);
        NeoForge.EVENT_BUS.addListener(BladeController::onClientTick);
        NeoForge.EVENT_BUS.addListener(BladeController::onInteraction);
        NeoForge.EVENT_BUS.addListener(CutFxManager::onClientTick);
        NeoForge.EVENT_BUS.addListener(CutFxManager::onRenderStage);
        modBus.addListener((RegisterGuiLayersEvent e) -> e.registerAboveAll(
                ResourceLocation.fromNamespaceAndPath(PhysicsSaber.MOD_ID, "impact_frame"), ImpactFrameOverlay::render));
        ClientAutopilot.registerIfEnabled(); // development-only screenshots
    }
}
