package dev.physicssaber.network;

import dev.physicssaber.PhysicsSaber;
import net.minecraft.network.RegistryFriendlyByteBuf;
import net.minecraft.network.codec.StreamCodec;
import net.minecraft.network.protocol.common.custom.CustomPacketPayload;
import net.minecraft.resources.ResourceLocation;

/**
 * Client to server: the player swung the lightsaber. Only the swing's on-screen direction comes from
 * the client (radians, counter-clockwise from screen-right). The server takes the eye position and view
 * direction from its own copy of the player, and it decides everything that is cut.
 */
public record SaberSwingPayload(float screenAngle) implements CustomPacketPayload {
    public static final Type<SaberSwingPayload> TYPE =
            new Type<>(ResourceLocation.fromNamespaceAndPath(PhysicsSaber.MOD_ID, "saber_swing"));

    public static final StreamCodec<RegistryFriendlyByteBuf, SaberSwingPayload> STREAM_CODEC = StreamCodec.of(
            (buf, p) -> buf.writeFloat(p.screenAngle),
            buf -> new SaberSwingPayload(buf.readFloat()));

    @Override
    public Type<? extends CustomPacketPayload> type() { return TYPE; }
}
