package dev.physicssaber.network;

import dev.physicssaber.PhysicsSaber;
import net.minecraft.network.RegistryFriendlyByteBuf;
import net.minecraft.network.codec.StreamCodec;
import net.minecraft.network.protocol.common.custom.CustomPacketPayload;
import net.minecraft.resources.ResourceLocation;

/**
 * One cut, for client effects (slash trail, impact frame, sparks): the centre of the cut cross-section,
 * the cut plane's normal, the in-plane direction the cut swept, and the cross-section's radius. Purely
 * cosmetic; the geometry itself arrives with the new fragments.
 */
public record CutFxPayload(double x, double y, double z, float nx, float ny, float nz,
                           float sx, float sy, float sz, float radius, int seed) implements CustomPacketPayload {
    public static final Type<CutFxPayload> TYPE =
            new Type<>(ResourceLocation.fromNamespaceAndPath(PhysicsSaber.MOD_ID, "cut_fx"));

    public static final StreamCodec<RegistryFriendlyByteBuf, CutFxPayload> STREAM_CODEC = StreamCodec.of(
            (buf, p) -> {
                buf.writeDouble(p.x); buf.writeDouble(p.y); buf.writeDouble(p.z);
                buf.writeFloat(p.nx); buf.writeFloat(p.ny); buf.writeFloat(p.nz);
                buf.writeFloat(p.sx); buf.writeFloat(p.sy); buf.writeFloat(p.sz);
                buf.writeFloat(p.radius);
                buf.writeInt(p.seed);
            },
            buf -> new CutFxPayload(buf.readDouble(), buf.readDouble(), buf.readDouble(),
                    buf.readFloat(), buf.readFloat(), buf.readFloat(),
                    buf.readFloat(), buf.readFloat(), buf.readFloat(),
                    buf.readFloat(), buf.readInt()));

    @Override
    public Type<? extends CustomPacketPayload> type() { return TYPE; }
}
