package dev.physicssaber.client;

import com.mojang.blaze3d.vertex.PoseStack;
import com.mojang.blaze3d.vertex.VertexConsumer;
import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.core.lighting.ColoredSplash;
import net.minecraft.client.renderer.LightTexture;
import net.minecraft.client.renderer.MultiBufferSource;
import net.minecraft.client.renderer.RenderType;
import net.minecraft.client.renderer.texture.OverlayTexture;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Direction;
import net.minecraft.resources.ResourceLocation;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.state.BlockState;

/**
 * Tints the light a hot cut casts. {@link DynamicLights} brightens the world through the lightmap,
 * which has a single colourless block-light channel. This adds the glow colour additively onto the
 * exposed faces of full blocks around the light, so the ground under a neon-red cut actually turns
 * red. It is drawn like vanilla's entity shadows (block faces near the entity), through
 * {@code RenderType.eyes}, so shader packs treat it as emissive too.
 */
final class LightSplashRenderer {
    static final ResourceLocation TEXTURE =
            ResourceLocation.fromNamespaceAndPath(PhysicsSaber.MOD_ID, "textures/misc/light_splash.png");
    /** Lifts quads off the block face to avoid z-fighting with the terrain. */
    private static final double OFFSET = 0.004;
    private static final float MIN_VISIBLE = 1f / 255f;

    private LightSplashRenderer() {}

    /**
     * @param lx,ly,lz  light position (world)
     * @param ex,ey,ez  origin of {@code pose} (world): the entity's render position
     */
    static void render(Level level, double lx, double ly, double lz, float[] color, double luminance, float strength,
                       double ex, double ey, double ez, PoseStack pose, MultiBufferSource buffers) {
        double radius = ColoredSplash.radius(luminance);
        if (radius <= 0) return;
        int r = (int) Math.ceil(radius);
        int cx = (int) Math.floor(lx), cy = (int) Math.floor(ly), cz = (int) Math.floor(lz);
        BlockPos.MutableBlockPos p = new BlockPos.MutableBlockPos();
        BlockPos.MutableBlockPos q = new BlockPos.MutableBlockPos();
        PoseStack.Pose last = pose.last();
        VertexConsumer vc = null;
        double[] ix = new double[4], iy = new double[4], iz = new double[4];
        float[] inten = new float[4];
        for (int bx = cx - r; bx <= cx + r; bx++)
            for (int by = cy - r; by <= cy + r; by++)
                for (int bz = cz - r; bz <= cz + r; bz++) {
                    p.set(bx, by, bz);
                    BlockState state = level.getBlockState(p);
                    if (state.isAir() || !state.isCollisionShapeFullBlock(level, p)) continue;
                    for (Direction d : Direction.values()) {
                        int nx = d.getStepX(), ny = d.getStepY(), nz = d.getStepZ();
                        double fx = bx + 0.5 + 0.5 * nx, fy = by + 0.5 + 0.5 * ny, fz = bz + 0.5 + 0.5 * nz;
                        if ((lx - fx) * nx + (ly - fy) * ny + (lz - fz) * nz <= 0) continue; // faces away
                        q.setWithOffset(p, d);
                        BlockState neighbour = level.getBlockState(q);
                        if (!neighbour.isAir() && neighbour.isCollisionShapeFullBlock(level, q)) continue; // hidden
                        // Face corners: the two in-plane axes of this face.
                        int ux = ny != 0 ? 1 : 0, uy = ny != 0 ? 0 : 1, uz = 0;
                        int vx = nz != 0 ? 1 : 0, vy = 0, vz = nz != 0 ? 0 : 1;
                        if (nx != 0) { ux = 0; uy = 1; uz = 0; vx = 0; vy = 0; vz = 1; }
                        float max = 0;
                        for (int k = 0; k < 4; k++) {
                            double su = (k == 1 || k == 2) ? 0.5 : -0.5, sv = (k >= 2) ? 0.5 : -0.5;
                            ix[k] = fx + ux * su + vx * sv + nx * OFFSET;
                            iy[k] = fy + uy * su + vy * sv + ny * OFFSET;
                            iz[k] = fz + uz * su + vz * sv + nz * OFFSET;
                            inten[k] = strength * (float) ColoredSplash.intensity(lx - ix[k], ly - iy[k], lz - iz[k], nx, ny, nz, radius);
                            max = Math.max(max, inten[k]);
                        }
                        if (max * color[0] < MIN_VISIBLE) continue;
                        if (vc == null) vc = buffers.getBuffer(RenderType.eyes(TEXTURE));
                        // Both windings; the back one is culled whichever way this face's corners turn.
                        for (int k = 0; k < 4; k++) vertex(vc, last, ix[k] - ex, iy[k] - ey, iz[k] - ez, color, inten[k], nx, ny, nz);
                        for (int k = 3; k >= 0; k--) vertex(vc, last, ix[k] - ex, iy[k] - ey, iz[k] - ez, color, inten[k], nx, ny, nz);
                    }
                }
    }

    private static void vertex(VertexConsumer vc, PoseStack.Pose pose, double x, double y, double z,
                               float[] color, float i, int nx, int ny, int nz) {
        vc.addVertex(pose, (float) x, (float) y, (float) z)
                .setColor(color[0] * i, color[1] * i, color[2] * i, 1.0f)
                .setUv(0.5f, 0.5f)
                .setOverlay(OverlayTexture.NO_OVERLAY)
                .setLight(LightTexture.FULL_BRIGHT)
                .setNormal(pose, nx, ny, nz);
    }
}
