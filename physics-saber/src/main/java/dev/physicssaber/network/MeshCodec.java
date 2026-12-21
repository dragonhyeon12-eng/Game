package dev.physicssaber.network;

import dev.physicssaber.core.geometry.TriMesh;
import net.minecraft.network.FriendlyByteBuf;

/**
 * Wire format for fragment meshes. Positions are sent as floats in centre-of-mass local space
 * (small magnitudes, so float precision is ample); indices and surface ids as var-ints.
 */
public final class MeshCodec {
    /** Refuse absurd payloads (protects clients from malformed or hostile packets). */
    public static final int MAX_TRIANGLES = 65536;

    private MeshCodec() {}

    public static void write(FriendlyByteBuf buf, TriMesh mesh) {
        buf.writeVarInt(mesh.vertexCount());
        for (int v = 0; v < mesh.vertexCount(); v++) {
            buf.writeFloat((float) mesh.x(v));
            buf.writeFloat((float) mesh.y(v));
            buf.writeFloat((float) mesh.z(v));
        }
        buf.writeVarInt(mesh.triangleCount());
        for (int t = 0; t < mesh.triangleCount(); t++) {
            for (int c = 0; c < 3; c++) buf.writeVarInt(mesh.index(t, c));
            for (int c = 0; c < 3; c++) {
                buf.writeFloat(mesh.u(t, c));
                buf.writeFloat(mesh.v(t, c));
            }
            buf.writeVarInt(mesh.surface(t));
        }
    }

    public static TriMesh read(FriendlyByteBuf buf) {
        int nv = buf.readVarInt();
        if (nv < 0 || nv > MAX_TRIANGLES * 3) throw new IllegalArgumentException("bad vertex count " + nv);
        double[] pos = new double[nv * 3];
        for (int i = 0; i < pos.length; i++) pos[i] = buf.readFloat();
        int nt = buf.readVarInt();
        if (nt < 0 || nt > MAX_TRIANGLES) throw new IllegalArgumentException("bad triangle count " + nt);
        int[] idx = new int[nt * 3];
        float[] uv = new float[nt * 6];
        int[] surf = new int[nt];
        for (int t = 0; t < nt; t++) {
            for (int c = 0; c < 3; c++) idx[t * 3 + c] = buf.readVarInt();
            for (int c = 0; c < 6; c++) uv[t * 6 + c] = buf.readFloat();
            surf[t] = buf.readVarInt();
        }
        return new TriMesh(pos, idx, uv, surf);
    }
}
