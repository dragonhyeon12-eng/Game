package dev.physicssaber.client;

import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.registry.ModEntities;
import net.neoforged.api.distmarker.Dist;
import net.neoforged.bus.api.IEventBus;
import net.neoforged.fml.common.Mod;
import net.neoforged.neoforge.client.event.EntityRenderersEvent;

/** Client entrypoint; never loaded on dedicated servers. */
@Mod(value = PhysicsSaber.MOD_ID, dist = Dist.CLIENT)
public final class PhysicsSaberClient {
    public PhysicsSaberClient(IEventBus modBus) {
        modBus.addListener((EntityRenderersEvent.RegisterRenderers e) ->
                e.registerEntityRenderer(ModEntities.FRAGMENT.get(), FragmentRenderer::new));
        ClientAutopilot.registerIfEnabled(); // development-only screenshots
    }
}
