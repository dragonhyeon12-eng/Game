package dev.physicssaber.client;

import com.mojang.blaze3d.vertex.PoseStack;
import com.mojang.blaze3d.vertex.VertexConsumer;
import net.minecraft.client.resources.model.ModelBakery;
import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.core.fragment.GlowStyle;
import dev.physicssaber.core.geometry.CutSurfaceStats;
import dev.physicssaber.core.lighting.LightField;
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
import net.minecraft.world.phys.Vec3;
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
 *       colour and brightness follow the configured {@link GlowStyle} (neon red by default) and the
 *       synchronised thermal state, plus a soft camera-facing halo standing in for bloom. The light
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
    /** Soft radial sprite used for the bloom-substitute halo. */
    public static final ResourceLocation HALO_TEXTURE =
            ResourceLocation.fromNamespaceAndPath(PhysicsSaber.MOD_ID, "textures/misc/glow_halo.png");
    private static final float HALO_STRENGTH_NEON = 0.85f, HALO_STRENGTH = 0.45f;
    private static final float HALO_CORE_STRENGTH = 0.7f, HALO_CORE_SIZE = 0.4f;
    private static final float SPLASH_STRENGTH_NEON = 0.9f, SPLASH_STRENGTH = 0.35f;

    private record FaceMaterial(TextureAtlasSprite sprite, float r, float g, float b) {}

    /**
     * How one palette entry is drawn: its sprite and tint per face direction, and whether its block
     * renders in the translucent chunk layer (stained glass, ice...), which needs its own pass.
     */
    private record StateMaterial(FaceMaterial[] faces, boolean translucent) {}

    /** Per-renderer cache; renderers are rebuilt on resource reload, so sprites never go stale. */
    private final Map<BlockState, StateMaterial> materials = new HashMap<>();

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

        StateMaterial[] palette = materialsFor(entity);
        // Pass 1: original surfaces with their own block's texture (block atlas): opaque and cutout
        // blocks first, then translucent ones. Each buffer is filled completely before the next one is
        // requested, as required by immediate-mode buffer sources.
        boolean anyTranslucent = false;
        VertexConsumer atlas = buffers.getBuffer(RenderType.entityCutout(TextureAtlas.LOCATION_BLOCKS));
        for (int t = 0; t < mesh.triangleCount(); t++) {
            int s = mesh.surface(t);
            if (SurfaceIds.isCut(s)) continue;
            StateMaterial sm = palette[Math.min(SurfaceIds.material(s), palette.length - 1)];
            if (sm.translucent) { anyTranslucent = true; continue; }
            FaceMaterial m = sm.faces[SurfaceIds.face(s)];
            emitTriangle(atlas, last, mesh, t, m.sprite, m.r, m.g, m.b, packedLight);
        }
        if (anyTranslucent) {
            VertexConsumer glass = buffers.getBuffer(RenderType.entityTranslucent(TextureAtlas.LOCATION_BLOCKS));
            for (int t = 0; t < mesh.triangleCount(); t++) {
                int s = mesh.surface(t);
                if (SurfaceIds.isCut(s)) continue;
                StateMaterial sm = palette[Math.min(SurfaceIds.material(s), palette.length - 1)];
                if (!sm.translucent) continue;
                FaceMaterial m = sm.faces[SurfaceIds.face(s)];
                emitTriangle(glass, last, mesh, t, m.sprite, m.r, m.g, m.b, packedLight);
            }
        }
        // Mining cracks: vanilla's block-breaking stages over every surface, on the mesh's own block-local
        // UVs, so the cracks line up with each block of the piece.
        int crack = entity.crackStage();
        if (crack >= 0) {
            VertexConsumer cracks = buffers.getBuffer(ModelBakery.DESTROY_TYPES.get(Math.min(crack, ModelBakery.DESTROY_TYPES.size() - 1)));
            for (int t = 0; t < mesh.triangleCount(); t++) emitTriangle(cracks, last, mesh, t, null, 1, 1, 1, packedLight);
        }
        // Pass 2: cut surfaces. Physically, what we see is reflected light off charred rock plus the
        // light the hot rock emits, so the emission goes in its own additive layer (pass 3).
        double now = entity.level().getGameTime() + partialTick;
        GlowStyle style = ClientConfig.glowStyle();
        boolean overlay = ClientConfig.emissiveOverlay();
        VertexConsumer cut = buffers.getBuffer(RenderType.entitySolid(CUT_TEXTURE));
        boolean anyGlow = false;
        for (int t = 0; t < mesh.triangleCount(); t++) {
            int s = mesh.surface(t);
            if (!SurfaceIds.isCut(s)) continue;
            float[] glow = style.core(entity.heat(SurfaceIds.cutSerial(s), now));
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
        // Neon is overdriven: the additive layer is laid down twice so the texture grain saturates and
        // the face reads as a blown-out light source rather than a lit surface.
        if (overlay && anyGlow) {
            VertexConsumer emissive = buffers.getBuffer(RenderType.eyes(GLOW_TEXTURE));
            int layers = style == GlowStyle.NEON ? 2 : 1;
            for (int t = 0; t < mesh.triangleCount(); t++) {
                int s = mesh.surface(t);
                if (!SurfaceIds.isCut(s)) continue;
                float[] glow = style.core(entity.heat(SurfaceIds.cutSerial(s), now));
                if (glow[0] <= GLOW_EPSILON) continue;
                for (int l = 0; l < layers; l++)
                    emitTriangle(emissive, last, mesh, t, null, glow[0], glow[1], glow[2], LightTexture.FULL_BRIGHT);
            }
        }
        pose.popPose();
        if (anyGlow && ClientConfig.glowHalo()) renderHalos(entity, style, now, state, scale, ex, ey, ez, pose, buffers);
        if (anyGlow && ClientConfig.coloredLight() && DynamicLights.isEnabled()) renderSplash(entity, style, now, state, scale, ex, ey, ez, pose, buffers);
        super.render(entity, yaw, partialTick, pose, buffers, packedLight);
    }

    /**
     * A soft camera-facing additive glow over each hot cut, the stand-in for bloom when no shader pack
     * is active (packs bloom the emissive layer themselves; the halo then just adds to it). Fades out
     * as the cut turns away from the camera, since a hidden face would not bloom.
     */
    private void renderHalos(FragmentEntity entity, GlowStyle style, double now, StateBuffer.Snapshot state, float scale,
                             double ex, double ey, double ez, PoseStack pose, MultiBufferSource buffers) {
        Vec3 cam = entityRenderDispatcher.camera.getPosition();
        Quaternion q = state.orientation();
        float strength = style == GlowStyle.NEON ? HALO_STRENGTH_NEON : HALO_STRENGTH;
        VertexConsumer vc = null;
        for (CutSurfaceStats cs : entity.cutStats()) {
            double heat = entity.heat(cs.serial(), now);
            float[] glow = style.glow(heat);
            if (glow[0] <= GLOW_EPSILON) continue;
            Vector3 c = state.position().add(q.rotate(cs.centroid().scale(scale)));
            Vector3 n = q.rotate(cs.normal());
            Vector3 toCam = new Vector3(cam.x - c.x(), cam.y - c.y(), cam.z - c.z());
            double dist = toCam.length();
            if (dist < 1e-3) continue;
            toCam = toCam.scale(1 / dist);
            double facing = Mth.clamp((n.dot(toCam) + 0.1) / 0.6, 0, 1);
            float vis = (float) (facing * facing * (3 - 2 * facing)) * strength;
            if (vis <= 0.004f) continue;
            float radius = (float) ((0.5 + 1.1 * Math.sqrt(cs.area())) * scale);
            // Pull the sprite toward the camera so the fragment's own body does not clip it in half.
            double pull = Math.min(radius * 0.8, dist * 0.5);
            if (vc == null) vc = buffers.getBuffer(RenderType.eyes(HALO_TEXTURE));
            pose.pushPose();
            pose.translate(c.x() + toCam.x() * pull - ex, c.y() + toCam.y() * pull - ey, c.z() + toCam.z() * pull - ez);
            pose.mulPose(entityRenderDispatcher.cameraOrientation());
            PoseStack.Pose p = pose.last();
            haloSprite(vc, p, radius, glow[0] * vis, glow[1] * vis, glow[2] * vis);
            // White-hot centre: a tighter white sprite inside the coloured one, fading as the cut turns red.
            float white = (float) style.whiteness(heat) * vis * HALO_CORE_STRENGTH;
            if (white > 0.004f) haloSprite(vc, p, radius * HALO_CORE_SIZE, white, white, white);
            pose.popPose();
        }
    }

    /** Tints the surroundings with the glow colour around the brightest hot cut (see {@link LightSplashRenderer}). */
    private void renderSplash(FragmentEntity entity, GlowStyle style, double now, StateBuffer.Snapshot state, float scale,
                              double ex, double ey, double ez, PoseStack pose, MultiBufferSource buffers) {
        CutSurfaceStats best = null;
        double bestLum = 0, bestHeat = 0;
        for (CutSurfaceStats cs : entity.cutStats()) {
            double heat = entity.heat(cs.serial(), now);
            double lum = LightField.luminance(style.emission(heat), cs.area(), ClientConfig.intensity()) * scale;
            if (lum > bestLum) { bestLum = lum; best = cs; bestHeat = heat; }
        }
        if (best == null || bestLum < 0.5) return;
        Quaternion q = state.orientation();
        // Lift the light slightly off the cut face so the face's own block neighbours are lit from outside.
        Vector3 c = state.position().add(q.rotate(best.centroid().scale(scale).add(best.normal().scale(0.3))));
        float[] hue = style.hue(bestHeat);
        float strength = (float) (bestLum / LightField.MAX_LEVEL) * (style == GlowStyle.NEON ? SPLASH_STRENGTH_NEON : SPLASH_STRENGTH);
        LightSplashRenderer.render(entity.level(), c.x(), c.y(), c.z(), hue, bestLum, strength, ex, ey, ez, pose, buffers);
    }

    private static void haloSprite(VertexConsumer vc, PoseStack.Pose p, float radius, float r, float g, float b) {
        // Both windings, so the sprite survives back-face culling whichever way the camera basis turns.
        haloVertex(vc, p, -radius, -radius, 0, 1, r, g, b);
        haloVertex(vc, p, radius, -radius, 1, 1, r, g, b);
        haloVertex(vc, p, radius, radius, 1, 0, r, g, b);
        haloVertex(vc, p, -radius, radius, 0, 0, r, g, b);
        haloVertex(vc, p, -radius, radius, 0, 0, r, g, b);
        haloVertex(vc, p, radius, radius, 1, 0, r, g, b);
        haloVertex(vc, p, radius, -radius, 1, 1, r, g, b);
        haloVertex(vc, p, -radius, -radius, 0, 1, r, g, b);
    }

    private static void haloVertex(VertexConsumer vc, PoseStack.Pose pose, float x, float y, float u, float v,
                                   float r, float g, float b) {
        vc.addVertex(pose, x, y, 0).setColor(r, g, b, 1.0f).setUv(u, v).setOverlay(OverlayTexture.NO_OVERLAY)
                .setLight(LightTexture.FULL_BRIGHT).setNormal(pose, 0, 0, 1);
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

    private StateMaterial[] materialsFor(FragmentEntity entity) {
        StateMaterial[] out = new StateMaterial[entity.paletteSize()];
        for (int i = 0; i < out.length; i++) out[i] = materialFor(entity, entity.material(i));
        return out;
    }

    private StateMaterial materialFor(FragmentEntity entity, BlockState state) {
        StateMaterial cached = materials.get(state);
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
        boolean translucent = model.getRenderTypes(state, RandomSource.create(42L), ModelData.EMPTY).contains(RenderType.translucent());
        StateMaterial m = new StateMaterial(result, translucent);
        materials.put(state, m);
        return m;
    }

    private static BakedQuad firstQuad(List<BakedQuad> quads, Direction dir) {
        for (BakedQuad q : quads) if (q.getDirection() == dir) return q;
        return null;
    }
}
