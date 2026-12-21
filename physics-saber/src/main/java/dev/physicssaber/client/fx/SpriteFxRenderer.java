package dev.physicssaber.client.fx;

import com.mojang.blaze3d.vertex.PoseStack;
import com.mojang.blaze3d.vertex.VertexConsumer;
import dev.physicssaber.core.fx.Flipbook;
import dev.physicssaber.core.math.Vector3;
import net.minecraft.client.renderer.LightTexture;
import net.minecraft.client.renderer.MultiBufferSource;
import net.minecraft.client.renderer.RenderType;
import net.minecraft.client.renderer.texture.OverlayTexture;
import net.minecraft.world.phys.Vec3;

import java.util.List;

/**
 * Draws the cut effects from the hand-drawn sprite sheets ({@link FxSprite}): each is a flipbook on a
 * camera-facing quad, turned so its main line runs along the cut as seen on screen.
 * <p>
 * Every sprite is drawn twice: alpha-blended with the original sheet, which keeps the black ink
 * strokes and reads on bright daylight backgrounds, then added on top through {@code RenderType.eyes}
 * with the premultiplied copy, which makes the red and white glow at night and is what shader packs
 * treat as emissive (so it blooms). Black adds nothing in the second pass.
 * <p>
 * Layers are pulled toward the camera by slightly different amounts so they stack in a fixed order
 * (crescent at the back, sparks in front) instead of fighting in the depth buffer.
 */
final class SpriteFxRenderer {
    /** Strength of the additive glow layer over the alpha-blended drawing. */
    private static final float GLOW_GAIN = 0.6f;
    private static final FxSprite[] ORDER = {
            FxSprite.CRESCENT, FxSprite.SLASH_LINE, FxSprite.FLASH,
            FxSprite.BURST_CROSS, FxSprite.BURST_DIAGONAL, FxSprite.SPARKS};

    private SpriteFxRenderer() {}

    /** One sprite of one effect on this frame. */
    private record Placement(Vector3 centre, double rotation, double blocksPerPixel,
                             boolean mirrorX, boolean mirrorY, int frame) {}

    static void render(MultiBufferSource.BufferSource buffers, PoseStack.Pose pose, List<CutFxManager.Effect> effects,
                       double now, Vec3 cam, Vector3 right, Vector3 up) {
        for (FxSprite sprite : ORDER) {
            RenderType alpha = RenderType.entityTranslucent(sprite.texture);
            VertexConsumer vc = buffers.getBuffer(alpha);
            boolean any = false;
            for (CutFxManager.Effect fx : effects) {
                Placement p = place(sprite, fx, fx.age(now), cam, right, up);
                if (p == null) continue;
                quad(vc, pose, sprite, p, cam, right, up, 1f, 1f, false);
                any = true;
            }
            buffers.endBatch(alpha);
            if (!any) continue;
            RenderType glow = RenderType.eyes(sprite.glowTexture);
            vc = buffers.getBuffer(glow);
            for (CutFxManager.Effect fx : effects) {
                Placement p = place(sprite, fx, fx.age(now), cam, right, up);
                if (p != null) quad(vc, pose, sprite, p, cam, right, up, GLOW_GAIN, 1f, true);
            }
            buffers.endBatch(glow);
        }
    }

    /** Where, how large and which frame {@code sprite} is drawn for {@code fx}, or null if not at all. */
    private static Placement place(FxSprite sprite, CutFxManager.Effect fx, double age, Vec3 cam, Vector3 right, Vector3 up) {
        int frame = sprite.flipbook.frameAt(age);
        if (frame < 0) return null;
        double theta = fx.screenAngle; // the cut's direction on screen
        double burst = CutFxManager.burstSize(fx);
        double half = fx.arc.halfLength();
        switch (sprite) {
            case CRESCENT -> {
                if (fx.secondary) return null;
                double rot = Flipbook.alignRotation(theta, sprite.baseAngle, true);
                // The drawing bows towards its own "up"; flip it when the cut bows the other way on screen.
                Vector3 bow = CutFxManager.bowDirection(fx, cam);
                double phi = sprite.baseAngle + rot;
                double upX = -Math.sin(phi), upY = Math.cos(phi);
                boolean flip = bow.dot(right) * upX + bow.dot(up) * upY < 0;
                return new Placement(pulled(fx, cam, 0.25), rot, 1.5 * half / sprite.span, false, flip, frame);
            }
            case SLASH_LINE -> {
                // Kept for merged (secondary) cuts too: one thin line per cut plane shows every cut.
                double rot = Flipbook.alignRotation(theta, sprite.baseAngle, true);
                return new Placement(pulled(fx, cam, 0.27), rot, 1.8 * half / sprite.span, false, false, frame);
            }
            case FLASH -> {
                if (fx.secondary) return null;
                return new Placement(pulled(fx, cam, 0.29), 0, 1.1 * burst / sprite.span, false, false, frame);
            }
            case BURST_CROSS, BURST_DIAGONAL -> {
                if (fx.secondary || Flipbook.prefersCross(theta) != (sprite == FxSprite.BURST_CROSS)) return null;
                double rot = Flipbook.alignRotation(theta, sprite.baseAngle, true);
                return new Placement(pulled(fx, cam, 0.31), rot, 1.6 * burst / sprite.span, false, false, frame);
            }
            case SPARKS -> {
                if (fx.secondary) return null;
                // Sparks fly upwards in the world: turn the spray towards world up as seen on screen.
                double ux = right.y(), uy = up.y();
                double upAngle = (ux * ux + uy * uy < 0.04) ? Math.PI / 2 : Math.atan2(uy, ux);
                double rot = Flipbook.alignRotation(upAngle, sprite.baseAngle, false);
                boolean mirror = (fx.seed & 1) != 0;
                return new Placement(pulled(fx, cam, 0.33), rot, 2.0 * burst / sprite.span, mirror, false, frame);
            }
        }
        return null;
    }

    private static Vector3 pulled(CutFxManager.Effect fx, Vec3 cam, double extra) {
        return CutFxManager.towardCamera(fx.centre, cam, fx.radius + extra);
    }

    private static void quad(VertexConsumer vc, PoseStack.Pose pose, FxSprite sprite, Placement p, Vec3 cam,
                             Vector3 right, Vector3 up, float rgb, float a, boolean bothWindings) {
        // Cell corners in pixels relative to the anchor, y up (image rows run down).
        float x0 = -sprite.anchorX, x1 = FxSprite.CELL - sprite.anchorX;
        float yTop = sprite.anchorY, yBottom = sprite.anchorY - FxSprite.CELL;
        float u0 = (float) p.frame / sprite.flipbook.frames(), u1 = (float) (p.frame + 1) / sprite.flipbook.frames();
        float[][] corners = {{x0, yTop, u0, 0}, {x1, yTop, u1, 0}, {x1, yBottom, u1, 1}, {x0, yBottom, u0, 1}};
        double cos = Math.cos(p.rotation), sin = Math.sin(p.rotation), s = p.blocksPerPixel;
        Vector3[] world = new Vector3[4];
        for (int i = 0; i < 4; i++) {
            double lx = corners[i][0] * (p.mirrorX ? -1 : 1), ly = corners[i][1] * (p.mirrorY ? -1 : 1);
            double sx = (lx * cos - ly * sin) * s, sy = (lx * sin + ly * cos) * s;
            world[i] = p.centre.add(right.scale(sx)).add(up.scale(sy));
        }
        for (int i = 0; i < 4; i++) vertex(vc, pose, cam, world[i], corners[i][2], corners[i][3], rgb, a);
        if (bothWindings) {
            for (int i = 3; i >= 0; i--) vertex(vc, pose, cam, world[i], corners[i][2], corners[i][3], rgb, a);
        }
    }

    private static void vertex(VertexConsumer vc, PoseStack.Pose pose, Vec3 cam, Vector3 p, float u, float v, float rgb, float a) {
        vc.addVertex(pose, (float) (p.x() - cam.x), (float) (p.y() - cam.y), (float) (p.z() - cam.z))
                .setColor(rgb, rgb, rgb, a)
                .setUv(u, v)
                .setOverlay(OverlayTexture.NO_OVERLAY)
                .setLight(LightTexture.FULL_BRIGHT)
                // Straight up: vanilla's directional entity shading is then at its maximum, so the
                // drawing keeps its own colours.
                .setNormal(pose, 0, 1, 0);
    }
}
