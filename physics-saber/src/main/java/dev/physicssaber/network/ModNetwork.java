package dev.physicssaber.network;

import dev.physicssaber.client.ClientPayloadHandlers;
import net.neoforged.neoforge.network.event.RegisterPayloadHandlersEvent;
import net.neoforged.neoforge.network.registration.PayloadRegistrar;

public final class ModNetwork {
    public static final String PROTOCOL_VERSION = "1";

    private ModNetwork() {}

    public static void register(RegisterPayloadHandlersEvent event) {
        PayloadRegistrar registrar = event.registrar(PROTOCOL_VERSION);
        // The lambda defers loading the client-only handler class until a packet actually arrives on a client.
        registrar.playToClient(FragmentStatePayload.TYPE, FragmentStatePayload.STREAM_CODEC,
                (payload, context) -> ClientPayloadHandlers.handleFragmentState(payload, context));
        registrar.playToClient(CutFxPayload.TYPE, CutFxPayload.STREAM_CODEC,
                (payload, context) -> ClientPayloadHandlers.handleCutFx(payload, context));
    }
}
