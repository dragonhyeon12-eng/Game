package dev.physicssaber.client;

import com.mojang.blaze3d.vertex.PoseStack;
import com.mojang.blaze3d.vertex.VertexConsumer;
import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.core.fragment.Incandescence;
import dev.physicssaber.core.geometry.SurfaceIds;
import dev.physicssaber.core.geometry.TriMesh;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.entity.FragmentEntity;
import dev.physicssaber.entity.StateBuffer;
import net.minecraft.client.Minecraft;
import net.minecraft.client.renderer.LightTexture;
import net.minecraft.client.renderer.MultiBufferSource;
import net.minecraft.client.renderer.RenderType;
import net.minecraft.client.renderer.block.model.BakedQuad;
import net.minecraft.client.renderer.entity.EntityRenderer;
import net.minecraft.client.renderer.entity.EntityRendererProvider;
import net.minecraft.client.renderer.texture.OverlayTexture;
import net.minecraft.client.renderer.texture.TextureAtlas;
import net.minecraft.client.renderer.texture.TextureAtlasSprite;
import net.minecraft.client.resources.model.BakedModel;
import net.minecraft.core.Direction;
import net.minecraft.resources.ResourceLocation;
import net.minecraft.util.Mth;
import net.minecraft.util.RandomSource;
import net.minecraft.world.level.block.state.BlockState;
import net.neoforged.neoforge.client.model.data.ModelData;
import org.joml.Quaternionf;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Draws a fragment's triangle mesh at its interpolated server state.
 * <ul>
 *   <li>Original faces use the material block's own baked-model sprites (per face direction) and
 *       tint (e.g. grass), with the mesh's preserved per-corner UVs mapped into the sprite.</li>
 *   <li>Cut faces are charred rock (lit like everything else) plus an additive emissive layer whose
 *       colour and brightness follow the black-body glow of the synchronised thermal state. The light
 *       they cast on the world is handled separately by {@link DynamicLights}.</li>
 * </ul>
 * Triangles are submitted to the entity QUADS pipeline as degenerate quads (last vertex repeated).
 */
public final class FragmentRenderer extends EntityRenderer<FragmentEntity> {
    public static final ResourceLocation CUT_TEXTURE =
            ResourceLocation.fromNamespaceAndPath(PhysicsSaber.MOD_ID, "textures/misc/cut_surface.png");

    /** Additive emission layer for hot cuts (with LabPBR {@code _s} emission map for shader packs). */
    public static final ResourceLocation GLOW_TEXTURE =
            ResourceLocation.fromNamespaceAndPath(PhysicsSaber.MOD_ID, "textures/misc/cut_surface_glow.png");
    /** Albedo of a cut once it has cooled: charred, slightly warm black. */
    private static final float CHAR_R = 0.10f, CHAR_G = 0.09f, CHAR_B = 0.085f;
    private static final float GLOW_EPSILON = 1f / 255f;

    private record FaceMaterial(TextureAtlasSprite sprite, float r, float g, float b) {}

    /** Per-renderer cache; renderers are rebuilt on resource reload, so sprites never go stale. */
    private final Map<BlockState, FaceMaterial[]> materials = new HashMap<>();

    public FragmentRenderer(EntityRendererProvider.Context context) {
        super(context);
        this.shadowRadius = 0.0f;
    }

    @Override
    public ResourceLocation getTextureLocation(FragmentEntity entity) {
        return TextureAtlas.LOCATION_BLOCKS;
    }

    @Override
    public void render(FragmentEntity entity, float yaw, float partialTick, PoseStack pose, MultiBufferSource buffers, int packedLight) {
        TriMesh mesh = entity.mesh();
        if (mesh.isEmpty()) return;
        float scale = entity.renderScale(partialTick);
        if (scale <= 0) return;
        StateBuffer.Snapshot state = entity.renderState(partialTick);
        // The dispatcher has translated to the entity's (vanilla-lerped) position; move to the physics state instead.
        double ex = Mth.lerp(partialTick, entity.xOld, entity.getX());
        double ey = Mth.lerp(partialTick, entity.yOld, entity.getY());
        double ez = Mth.lerp(partialTick, entity.zOld, entity.getZ());
        Quaternion q = state.orientation();
        pose.pushPose();
        pose.translate(state.position().x() - ex, state.position().y() - ey, state.position().z() - ez);
        pose.mulPose(new Quaternionf((float) q.x(), (float) q.y(), (float) q.z(), (float) q.w()));
        if (scale < 1) pose.scale(scale, scale, scale);
        PoseStack.Pose last = pose.last();

        FaceMaterial[] faces = materialsFor(entity);
        // Pass 1: original surfaces (block atlas). Each buffer is filled completely before the next
        // one is requested, as required by immediate-mode buffer sources.
        VertexConsumer atlas = buffers.getBuffer(RenderType.entityCutout(TextureAtlas.LOCATION_BLOCKS));
        for (int t = 0; t < mesh.triangleCount(); t++) {
            int s = mesh.surface(t);
            if (SurfaceIds.isCut(s)) continue;
            FaceMaterial m = faces[Math.floorMod(s, 6)];
            emitTriangle(atlas, last, mesh, t, m.sprite, m.r, m.g, m.b, packedLight);
        }
        // Pass 2: cut surfaces. Physically, what we see is reflected light off charred rock plus the
        // light the hot rock emits, so the emission goes in its own additive layer (pass 3).
        double now = entity.level().getGameTime() + partialTick;
        boolean overlay = ClientConfig.emissiveOverlay();
        VertexConsumer cut = buffers.getBuffer(RenderType.entitySolid(CUT_TEXTURE));
        boolean anyGlow = false;
        for (int t = 0; t < mesh.triangleCount(); t++) {
            int s = mesh.surface(t);
            if (!SurfaceIds.isCut(s)) continue;
            float[] glow = Incandescence.glow(entity.heat(SurfaceIds.cutSerial(s), now));
            boolean glowing = glow[0] > GLOW_EPSILON;
            anyGlow |= glowing;
            if (overlay || !glowing) {
                emitTriangle(cut, last, mesh, t, null, CHAR_R, CHAR_G, CHAR_B, packedLight);
            } else {
                // No overlay: fold the emission into the albedo and light it as self-illuminated.
                int light = LightTexture.pack(15, LightTexture.sky(packedLight));
                emitTriangle(cut, last, mesh, t, null,
                        Math.min(1, CHAR_R + glow[0]), Math.min(1, CHAR_G + glow[1]), Math.min(1, CHAR_B + glow[2]), light);
            }
        }
        // Pass 3: emission. RenderType.eyes is additive and unlit in vanilla; Iris routes it to the shader
        // pack's spider-eyes program, which packs treat as emissive (full-bright, bloom). The glow texture
        // also ships a LabPBR specular map whose alpha marks it emissive for packs that read PBR maps.
        if (overlay && anyGlow) {
            VertexConsumer emissive = buffers.getBuffer(RenderType.eyes(GLOW_TEXTURE));
            for (int t = 0; t < mesh.triangleCount(); t++) {
                int s = mesh.surface(t);
                if (!SurfaceIds.isCut(s)) continue;
                float[] glow = Incandescence.glow(entity.heat(SurfaceIds.cutSerial(s), now));
                if (glow[0] <= GLOW_EPSILON) continue;
                emitTriangle(emissive, last, mesh, t, null, glow[0], glow[1], glow[2], LightTexture.FULL_BRIGHT);
            }
        }
        pose.popPose();
        super.render(entity, yaw, partialTick, pose, buffers, packedLight);
    }

    private static void emitTriangle(VertexConsumer vc, PoseStack.Pose pose, TriMesh mesh, int t,
                                     TextureAtlasSprite sprite, float r, float g, float b, int light) {
        Vector3 n = mesh.faceNormalScaled(t).normalize();
        for (int k = 0; k < 4; k++) {
            int c = Math.min(k, 2);
            int v = mesh.index(t, c);
            float u = mesh.u(t, c), w = mesh.v(t, c);
            if (sprite != null) {
                u = sprite.getU(Mth.clamp(u, 0f, 1f));
                w = sprite.getV(Mth.clamp(w, 0f, 1f));
            }
            vc.addVertex(pose, (float) mesh.x(v), (float) mesh.y(v), (float) mesh.z(v))
                    .setColor(r, g, b, 1.0f)
                    .setUv(u, w)
                    .setOverlay(OverlayTexture.NO_OVERLAY)
                    .setLight(light)
                    .setNormal(pose, (float) n.x(), (float) n.y(), (float) n.z());
        }
    }

    private FaceMaterial[] materialsFor(FragmentEntity entity) {
        BlockState state = entity.material();
        FaceMaterial[] cached = materials.get(state);
        if (cached != null) return cached;
        Minecraft mc = Minecraft.getInstance();
        BakedModel model = mc.getBlockRenderer().getBlockModel(state);
        TextureAtlasSprite particle = model.getParticleIcon(ModelData.EMPTY);
        RandomSource random = RandomSource.create(42L);
        FaceMaterial[] result = new FaceMaterial[6];
        for (Direction dir : Direction.values()) {
            BakedQuad quad = firstQuad(model.getQuads(state, dir, random, ModelData.EMPTY, null), dir);
            if (quad == null) quad = firstQuad(model.getQuads(state, null, random, ModelData.EMPTY, null), dir);
            TextureAtlasSprite sprite = quad != null ? quad.getSprite() : particle;
            float r = 1, g = 1, b = 1;
            if (quad != null && quad.isTinted()) {
                int color = mc.getBlockColors().getColor(state, entity.level(), entity.blockPosition(), quad.getTintIndex());
                if (color != -1) {
                    r = ((color >> 16) & 0xFF) / 255f;
                    g = ((color >> 8) & 0xFF) / 255f;
                    b = (color & 0xFF) / 255f;
                }
            }
            result[dir.ordinal()] = new FaceMaterial(sprite, r, g, b);
        }
        materials.put(state, result);
        return result;
    }

    private static BakedQuad firstQuad(List<BakedQuad> quads, Direction dir) {
        for (BakedQuad q : quads) if (q.getDirection() == dir) return q;
        return null;
    }
}
