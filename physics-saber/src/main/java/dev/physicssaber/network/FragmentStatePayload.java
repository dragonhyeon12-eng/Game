package dev.physicssaber.network;

import dev.physicssaber.PhysicsSaber;
import net.minecraft.network.RegistryFriendlyByteBuf;
import net.minecraft.network.codec.StreamCodec;
import net.minecraft.network.protocol.common.custom.CustomPacketPayload;
import net.minecraft.resources.ResourceLocation;

/**
 * Authoritative rigid-body state of one fragment at server game time {@code gameTime}: centre of
 * mass position and orientation. Clients buffer these and interpolate (see FragmentEntity).
 */
public record FragmentStatePayload(int entityId, long gameTime, double x, double y, double z,
                                   float qw, float qx, float qy, float qz, boolean sleeping) implements CustomPacketPayload {
    public static final Type<FragmentStatePayload> TYPE =
            new Type<>(ResourceLocation.fromNamespaceAndPath(PhysicsSaber.MOD_ID, "fragment_state"));

    public static final StreamCodec<RegistryFriendlyByteBuf, FragmentStatePayload> STREAM_CODEC = StreamCodec.of(
            (buf, p) -> {
                buf.writeVarInt(p.entityId);
                buf.writeVarLong(p.gameTime);
                buf.writeDouble(p.x);
                buf.writeDouble(p.y);
                buf.writeDouble(p.z);
                buf.writeFloat(p.qw);
                buf.writeFloat(p.qx);
                buf.writeFloat(p.qy);
                buf.writeFloat(p.qz);
                buf.writeBoolean(p.sleeping);
            },
            buf -> new FragmentStatePayload(buf.readVarInt(), buf.readVarLong(), buf.readDouble(), buf.readDouble(),
                    buf.readDouble(), buf.readFloat(), buf.readFloat(), buf.readFloat(), buf.readFloat(), buf.readBoolean()));

    @Override
    public Type<? extends CustomPacketPayload> type() { return TYPE; }
}
