package dev.physicssaber.client;

import dev.physicssaber.entity.FragmentEntity;
import dev.physicssaber.client.fx.CutFxManager;
import dev.physicssaber.network.CutFxPayload;
import dev.physicssaber.network.FragmentStatePayload;
import net.minecraft.client.Minecraft;
import net.minecraft.world.entity.Entity;
import net.neoforged.neoforge.network.handling.IPayloadContext;

/** Client-only payload handlers. Only referenced from lambdas so dedicated servers never load this class. */
public final class ClientPayloadHandlers {
    private ClientPayloadHandlers() {}

    /** Runs on the client main thread (NeoForge's default handler thread). */
    public static void handleFragmentState(FragmentStatePayload payload, IPayloadContext context) {
        var level = Minecraft.getInstance().level;
        if (level == null) return;
        Entity e = level.getEntity(payload.entityId());
        if (e instanceof FragmentEntity fragment) fragment.acceptServerState(payload);
    }

    public static void handleCutFx(CutFxPayload payload, IPayloadContext context) {
        CutFxManager.spawn(payload);
    }
}
