package dev.physicssaber;

import com.mojang.logging.LogUtils;
import dev.physicssaber.config.SaberConfig;
import dev.physicssaber.lab.LabAutopilot;
import dev.physicssaber.lab.LabCommands;
import dev.physicssaber.network.ModNetwork;
import dev.physicssaber.registry.ModEntities;
import dev.physicssaber.server.ServerPhysics;
import net.neoforged.bus.api.IEventBus;
import net.neoforged.fml.ModContainer;
import net.neoforged.fml.common.Mod;
import net.neoforged.fml.config.ModConfig;
import net.neoforged.neoforge.common.NeoForge;
import org.slf4j.Logger;

/**
 * PHYSICS SABER - prototype 0.1 "geometry laboratory".
 * <p>
 * Layering: {@code dev.physicssaber.core.*} (geometry, physics; no Minecraft) is driven by the
 * server ({@code server}, {@code entity}), synchronised by {@code network} and drawn by
 * {@code client}. See README.md for the architecture.
 */
@Mod(PhysicsSaber.MOD_ID)
public final class PhysicsSaber {
    public static final String MOD_ID = "physicssaber";
    public static final Logger LOGGER = LogUtils.getLogger();

    public PhysicsSaber(IEventBus modBus, ModContainer container) {
        ModEntities.ENTITY_TYPES.register(modBus);
        modBus.addListener(ModNetwork::register);
        container.registerConfig(ModConfig.Type.SERVER, SaberConfig.SPEC);

        NeoForge.EVENT_BUS.addListener(ServerPhysics::onLevelTick);
        NeoForge.EVENT_BUS.addListener(ServerPhysics::onServerStopped);
        NeoForge.EVENT_BUS.addListener(LabCommands::onRegisterCommands);
        LabAutopilot.registerIfEnabled(); // development-only scripted scene
    }
}
