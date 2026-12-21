package dev.physicssaber.client.fx;

import com.mojang.blaze3d.vertex.PoseStack;
import com.mojang.blaze3d.vertex.VertexConsumer;
import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.client.ClientConfig;
import dev.physicssaber.core.fx.FxTiming;
import dev.physicssaber.core.fx.ImpactPattern;
import dev.physicssaber.core.fx.SlashArc;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.network.CutFxPayload;
import net.minecraft.client.Camera;
import net.minecraft.client.Minecraft;
import net.minecraft.client.multiplayer.ClientLevel;
import net.minecraft.client.renderer.LightTexture;
import net.minecraft.client.renderer.MultiBufferSource;
import net.minecraft.client.renderer.RenderType;
import net.minecraft.client.renderer.texture.OverlayTexture;
import net.minecraft.core.BlockPos;
import net.minecraft.resources.ResourceLocation;
import net.minecraft.world.phys.Vec3;
import net.neoforged.neoforge.client.event.ClientTickEvent;
import net.neoforged.neoforge.client.event.RenderLevelStageEvent;
import org.joml.Matrix4f;
import org.joml.Quaternionf;
import org.joml.Vector3f;
import org.joml.Vector4f;

import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;
import java.util.Random;

/**
 * Client cut effects, triggered by {@link CutFxPayload} (one per body cut, sent by the server).
 * With {@link EffectStyle#SPRITES} (the default) the slash, starburst, flash and spark spray are the
 * hand-drawn sprite animations drawn by {@link SpriteFxRenderer}, plus a few physical sparks and the
 * smoke from here. {@link EffectStyle#PROCEDURAL} draws everything as generated geometry:
 * <ul>
 *   <li><b>Slash trail</b>: a tapered crescent in the cut plane, neon red with a white core, drawn along
 *       its length in the first ticks, flanked by thin black accent strokes;</li>
 *   <li><b>Impact starburst</b>: camera-facing sharp spikes (a long pair along the slash, a cross pair,
 *       short secondaries) with a white flash at the centre;</li>
 *   <li><b>Sparks</b> sprayed out of the cut faces and a little red-tinted <b>smoke</b>, deliberately few;</li>
 *   <li>the screen-space <b>impact frame</b>, drawn by {@link ImpactFrameOverlay} from the screen positions
 *       computed here.</li>
 * </ul>
 * Additive layers use {@code RenderType.eyes}, which shader packs treat as emissive, so they bloom.
 * Everything is drawn at {@link RenderLevelStageEvent.Stage#AFTER_PARTICLES}, where the model-view matrix
 * already holds the camera rotation and positions are camera-relative.
 */
public final class CutFxManager {
    static final ResourceLocation SLASH_TEXTURE = ResourceLocation.fromNamespaceAndPath(PhysicsSaber.MOD_ID, "textures/fx/slash.png");
    static final ResourceLocation SOFT_TEXTURE = ResourceLocation.fromNamespaceAndPath(PhysicsSaber.MOD_ID, "textures/misc/glow_halo.png");
    /** Radial sprite whose alpha also falls off, for alpha-blended smoke. */
    static final ResourceLocation SMOKE_TEXTURE = ResourceLocation.fromNamespaceAndPath(PhysicsSaber.MOD_ID, "textures/fx/smoke.png");

    private static final int MAX_ACTIVE = 24;
    private static final int SPARKS = 14;
    private static final int PUFFS = 5;
    private static final double SMOKE_LIFE = 30;
    private static final double GRAVITY = 20; // blocks/s^2: sparks are light and fast, so they arc visibly
    private static final float[] RED = {1.0f, 0.04f, 0.07f};

    static final class Particle {
        double x, y, z, px, py, pz, vx, vy, vz;
        final double life;
        double age;

        Particle(double x, double y, double z, double vx, double vy, double vz, double life) {
            this.x = px = x; this.y = py = y; this.z = pz = z;
            this.vx = vx; this.vy = vy; this.vz = vz;
            this.life = life;
        }
    }

    /** One cut's effects. Screen fields are refreshed every rendered frame for the overlay. */
    static final class Effect {
        final Vector3 centre, normal, sweep, across;
        final double radius;
        final long seed;
        final double startTime;
        final SlashArc arc;
        final List<ImpactPattern.Spike> spikes;
        final List<Particle> sparks = new ArrayList<>();
        final List<Particle> puffs = new ArrayList<>();
        /**
         * Another cut landed at the same place in the same tick (several planes through one block):
         * this one keeps its slash and sparks but shares the first one's starburst, flash and screen frame.
         */
        boolean secondary;
        // Screen projection (normalised device coords), for ImpactFrameOverlay.
        boolean onScreen;
        float ndcX, ndcY, screenAngle;
        double distance;

        Effect(CutFxPayload p, double startTime) {
            centre = new Vector3(p.x(), p.y(), p.z());
            normal = new Vector3(p.nx(), p.ny(), p.nz()).normalize();
            sweep = new Vector3(p.sx(), p.sy(), p.sz()).normalize();
            across = normal.cross(sweep).normalize();
            radius = Math.max(0.1, p.radius());
            seed = p.seed();
            this.startTime = startTime;
            arc = SlashArc.forCut(radius);
            spikes = ImpactPattern.spikes(0, seed); // angles relative to the on-screen slash direction
            Random rnd = new Random(seed);
            for (int i = 0; i < SPARKS; i++) {
                Vector3 at = centre.add(sweep.scale((rnd.nextDouble() * 2 - 1) * radius * 0.9));
                double side = rnd.nextBoolean() ? 1 : -1;
                Vector3 v = normal.scale(side * (2 + rnd.nextDouble() * 3))
                        .add(sweep.scale(0.5 + rnd.nextDouble() * 2))
                        .add(0, 2 + rnd.nextDouble() * 2.5, 0)
                        .add(rnd.nextGaussian() * 0.6, rnd.nextGaussian() * 0.6, rnd.nextGaussian() * 0.6);
                sparks.add(new Particle(at.x(), at.y(), at.z(), v.x(), v.y(), v.z(), 6 + rnd.nextInt(9)));
            }
            for (int i = 0; i < PUFFS; i++) {
                Vector3 at = centre.add(sweep.scale((rnd.nextDouble() * 2 - 1) * radius * 0.8));
                puffs.add(new Particle(at.x(), at.y(), at.z(),
                        rnd.nextGaussian() * 0.15, 0.5 + rnd.nextDouble() * 0.4, rnd.nextGaussian() * 0.15,
                        SMOKE_LIFE * (0.7 + rnd.nextDouble() * 0.3)));
            }
        }

        double age(double now) {
            return now - startTime;
        }

        boolean finished(double now) {
            return age(now) > SMOKE_LIFE + 1;
        }
    }

    private static final List<Effect> active = new ArrayList<>();
    private static ClientLevel trackedLevel;

    private CutFxManager() {}

    /** Snapshot of the live effects for the overlay (render thread only). */
    static List<Effect> active() {
        return active;
    }

    static double now(float partialTick) {
        ClientLevel level = Minecraft.getInstance().level;
        return level == null ? 0 : level.getGameTime() + partialTick;
    }

    public static void spawn(CutFxPayload payload) {
        ClientLevel level = Minecraft.getInstance().level;
        if (level == null || !ClientConfig.cutEffects()) return;
        if (active.size() >= MAX_ACTIVE) active.remove(0);
        Effect fx = new Effect(payload, level.getGameTime());
        for (Effect other : active) {
            if (!other.secondary && other.startTime == fx.startTime
                    && other.centre.distance(fx.centre) < 1.5 + other.radius + fx.radius) {
                fx.secondary = true;
                break;
            }
        }
        active.add(fx);
    }

    public static void onClientTick(ClientTickEvent.Post event) {
        Minecraft mc = Minecraft.getInstance();
        if (mc.level != trackedLevel) {
            active.clear();
            trackedLevel = mc.level;
        }
        if (mc.level == null || mc.isPaused()) return;
        double now = mc.level.getGameTime();
        double dt = 0.05;
        for (Iterator<Effect> it = active.iterator(); it.hasNext(); ) {
            Effect fx = it.next();
            if (fx.finished(now)) { it.remove(); continue; }
            for (Particle s : fx.sparks) {
                s.px = s.x; s.py = s.y; s.pz = s.z;
                s.vy -= GRAVITY * dt;
                s.vx *= 0.94; s.vy *= 0.94; s.vz *= 0.94;
                s.x += s.vx * dt; s.y += s.vy * dt; s.z += s.vz * dt;
                if (solid(mc.level, s.x, s.y, s.z) && !solid(mc.level, s.px, s.py, s.pz)) {
                    // Bounce off the block it hit: undo the step and reflect, losing most of the energy.
                    s.x = s.px; s.y = s.py; s.z = s.pz;
                    if (solid(mc.level, s.px, s.py + s.vy * dt, s.pz)) s.vy = -s.vy * 0.35;
                    s.vx *= 0.5; s.vz *= 0.5;
                }
                s.age++;
            }
            for (Particle p : fx.puffs) {
                p.px = p.x; p.py = p.y; p.pz = p.z;
                p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt;
                p.vx *= 0.97; p.vz *= 0.97;
                p.age++;
            }
        }
    }

    private static boolean solid(ClientLevel level, double x, double y, double z) {
        BlockPos pos = BlockPos.containing(x, y, z);
        return level.getBlockState(pos).isCollisionShapeFullBlock(level, pos);
    }

    public static void onRenderStage(RenderLevelStageEvent event) {
        if (event.getStage() != RenderLevelStageEvent.Stage.AFTER_PARTICLES || active.isEmpty()) return;
        Minecraft mc = Minecraft.getInstance();
        if (mc.level == null) return;
        float partial = event.getPartialTick().getGameTimeDeltaPartialTick(false);
        double now = now(partial);
        Camera camera = event.getCamera();
        Vec3 cam = camera.getPosition();
        Quaternionf rot = camera.rotation();
        Vector3f r = new Vector3f(1, 0, 0).rotate(rot), u = new Vector3f(0, 1, 0).rotate(rot);
        Vector3 right = new Vector3(r.x, r.y, r.z), up = new Vector3(u.x, u.y, u.z);
        PoseStack.Pose pose = new PoseStack().last();
        MultiBufferSource.BufferSource buffers = mc.renderBuffers().bufferSource();

        for (Effect fx : active) project(fx, cam, right, up, event.getModelViewMatrix(), event.getProjectionMatrix());

        if (ClientConfig.effectStyle() == EffectStyle.SPRITES) {
            RenderType smoke = RenderType.entityTranslucent(SMOKE_TEXTURE);
            VertexConsumer vc = buffers.getBuffer(smoke);
            for (Effect fx : active) drawSmoke(vc, pose, fx, partial, cam, right, up);
            buffers.endBatch(smoke);
            SpriteFxRenderer.render(buffers, pose, active, now, cam, right, up);
            // A few real sparks on top of the drawn spray: they fly in 3D and bounce off blocks.
            RenderType glow = RenderType.eyes(SLASH_TEXTURE);
            vc = buffers.getBuffer(glow);
            for (Effect fx : active) drawSparks(vc, pose, fx, partial, cam, 2);
            buffers.endBatch(glow);
            return;
        }

        // Dark layers first (alpha-blended), then the additive light on top.
        RenderType dark = RenderType.entityTranslucent(SLASH_TEXTURE);
        VertexConsumer vc = buffers.getBuffer(dark);
        for (Effect fx : active) drawAccents(vc, pose, fx, fx.age(now), cam, right, up);
        buffers.endBatch(dark);

        RenderType smoke = RenderType.entityTranslucent(SMOKE_TEXTURE);
        vc = buffers.getBuffer(smoke);
        for (Effect fx : active) drawSmoke(vc, pose, fx, partial, cam, right, up);
        buffers.endBatch(smoke);

        RenderType glow = RenderType.eyes(SLASH_TEXTURE);
        vc = buffers.getBuffer(glow);
        for (Effect fx : active) {
            double age = fx.age(now);
            drawSlash(vc, pose, fx, age, cam);
            drawSparks(vc, pose, fx, partial, cam, 1);
            drawBurst(vc, pose, fx, age, cam, right, up);
        }
        buffers.endBatch(glow);

        RenderType flash = RenderType.eyes(SOFT_TEXTURE);
        vc = buffers.getBuffer(flash);
        for (Effect fx : active) drawFlash(vc, pose, fx, fx.age(now), cam, right, up);
        buffers.endBatch(flash);
    }

    // ---------------------------------------------------------------- projection for the overlay

    private static void project(Effect fx, Vec3 cam, Vector3 right, Vector3 up, Matrix4f modelView, Matrix4f projection) {
        Vector4f v = new Vector4f((float) (fx.centre.x() - cam.x), (float) (fx.centre.y() - cam.y), (float) (fx.centre.z() - cam.z), 1f);
        v.mul(modelView).mul(projection);
        fx.distance = fx.centre.distance(new Vector3(cam.x, cam.y, cam.z));
        if (v.w <= 0.05f) { fx.onScreen = false; return; }
        fx.ndcX = v.x / v.w;
        fx.ndcY = v.y / v.w;
        fx.onScreen = Math.abs(fx.ndcX) < 1.3f && Math.abs(fx.ndcY) < 1.3f;
        fx.screenAngle = (float) screenAngle(fx, right, up);
    }

    /** Angle of the slash direction as seen on screen (radians, counter-clockwise from screen right). */
    private static double screenAngle(Effect fx, Vector3 right, Vector3 up) {
        double x = fx.sweep.dot(right), y = fx.sweep.dot(up);
        return (x * x + y * y < 1e-4) ? Math.PI / 4 : Math.atan2(y, x);
    }

    // ---------------------------------------------------------------- slash trail

    private static void drawSlash(VertexConsumer vc, PoseStack.Pose pose, Effect fx, double age, Vec3 cam) {
        double fade = FxTiming.slashFade(age);
        if (fade <= 0) return;
        double reveal = FxTiming.slashReveal(age);
        double thin = 1 - 0.5 * Math.min(1, age / FxTiming.SLASH_LIFE);
        float f = (float) fade;
        ribbon(vc, pose, fx, 0, -1, -1 + 2 * reveal, thin, RED[0] * f, RED[1] * f, RED[2] * f, 1, cam);
        ribbon(vc, pose, fx, 0, -1, -1 + 2 * reveal, thin * 0.3, f, f, f, 1, cam);
    }

    private static void drawAccents(VertexConsumer vc, PoseStack.Pose pose, Effect fx, double age, Vec3 cam,
                                    Vector3 right, Vector3 up) {
        // Black strokes alongside the slash and between the burst spikes: the ink of an impact frame.
        double life = 6;
        if (age >= life || fx.secondary) return;
        float a = (float) (0.65 * (1 - age / life));
        double reveal = FxTiming.slashReveal(age);
        double off = 1.1;
        ribbon(vc, pose, fx, off, -0.75, Math.min(0.55, -1 + 2 * reveal), 0.3, 0, 0, 0, a, cam);
        ribbon(vc, pose, fx, -off, -0.45, Math.min(0.85, -1 + 2 * reveal), 0.25, 0, 0, 0, a, cam);
        double burst = fx.secondary ? 0 : FxTiming.burstFade(age);
        if (burst > 0) {
            Vector3 c = pullTowardCamera(fx, cam);
            double size = burstSize(fx) * FxTiming.burstScale(age);
            double base = screenAngle(fx, right, up);
            for (int i = 0; i < 3; i++) {
                double ang = base + Math.PI / 6 + i * (2 * Math.PI / 3);
                spike(vc, pose, c, right, up, cam, ang, 0.6 * size, 0.035 * size, 0, 0, 0, (float) (0.55 * burst));
            }
        }
    }

    /**
     * A strip following the arc's centreline from u0 to u1. The centreline lies in the cut plane, but
     * the strip's width faces the camera (as trail renderers do), so the slash stays readable even
     * when the cut plane is seen edge-on. {@code offset} shifts the strip sideways, in units of the
     * arc's maximum width, for the accent strokes.
     */
    private static void ribbon(VertexConsumer vc, PoseStack.Pose pose, Effect fx, double offset, double u0, double u1,
                               double widthScale, float r, float g, float b, float a, Vec3 cam) {
        if (u1 <= u0) return;
        int segments = 24;
        SlashArc arc = fx.arc;
        Vector3 bow = bowDirection(fx, cam);
        Vector3 prevL = null, prevR = null;
        double prevV = 0;
        for (int i = 0; i <= segments; i++) {
            double t = u0 + (u1 - u0) * i / segments;
            Vector3 p = fx.centre.add(fx.sweep.scale(arc.a(t))).add(bow.scale(arc.b(t)));
            p = towardCamera(p, cam, fx.radius + 0.25); // drawn in front of the fragments it cut through
            Vector3 tangent = fx.sweep.add(bow.scale(arc.slope(t))).normalize();
            Vector3 toCam = new Vector3(cam.x - p.x(), cam.y - p.y(), cam.z - p.z());
            Vector3 side = tangent.cross(toCam);
            if (side.length() < 1e-6) side = fx.across; // looking straight down the slash
            side = side.normalize();
            double half = arc.width(t) * widthScale * 0.5;
            Vector3 mid = p.add(side.scale(offset * arc.maxWidth()));
            Vector3 left = mid.add(side.scale(half)), rightP = mid.sub(side.scale(half));
            double v = (double) i / segments;
            if (prevL != null) {
                quad(vc, pose, cam, prevL, prevR, rightP, left, 0, 1, (float) prevV, (float) v, r, g, b, a);
            }
            prevL = left; prevR = rightP; prevV = v;
        }
    }

    // ---------------------------------------------------------------- impact starburst

    static double burstSize(Effect fx) {
        return 0.6 + fx.radius * 1.4;
    }

    /**
     * Direction the crescent bows in. Physically that is across the sweep within the cut plane, but
     * when the plane is seen edge-on that bow points at the camera and the crescent collapses into a
     * straight line, so it is turned to face the viewer as far as needed to stay readable.
     */
    static Vector3 bowDirection(Effect fx, Vec3 cam) {
        Vector3 view = new Vector3(fx.centre.x() - cam.x, fx.centre.y() - cam.y, fx.centre.z() - cam.z);
        if (view.length() < 1e-3) return fx.across;
        view = view.normalize();
        Vector3 onScreen = fx.across.sub(view.scale(view.dot(fx.across)));
        Vector3 screenPerp = fx.sweep.cross(view);
        if (screenPerp.length() < 1e-3) return fx.across;
        screenPerp = screenPerp.normalize();
        if (screenPerp.dot(fx.across) < 0) screenPerp = screenPerp.scale(-1);
        double visible = onScreen.length(); // 1 when the plane faces the camera, 0 edge-on
        double k = Math.min(1, visible / 0.6);
        return fx.across.scale(k).add(screenPerp.scale(1 - k)).normalize();
    }

    static Vector3 towardCamera(Vector3 p, Vec3 cam, double amount) {
        Vector3 to = new Vector3(cam.x - p.x(), cam.y - p.y(), cam.z - p.z());
        double d = to.length();
        return d < 1e-3 ? p : p.add(to.scale(Math.min(amount, d * 0.5) / d));
    }

    /** The burst sits in front of the cut so the fragments do not hide half of it. */
    private static Vector3 pullTowardCamera(Effect fx, Vec3 cam) {
        Vector3 to = new Vector3(cam.x - fx.centre.x(), cam.y - fx.centre.y(), cam.z - fx.centre.z());
        double d = to.length();
        if (d < 1e-3) return fx.centre;
        return fx.centre.add(to.scale(Math.min(fx.radius + 0.3, d * 0.5) / d));
    }

    private static void drawBurst(VertexConsumer vc, PoseStack.Pose pose, Effect fx, double age, Vec3 cam,
                                  Vector3 right, Vector3 up) {
        double fade = FxTiming.burstFade(age);
        if (fade <= 0 || fx.secondary) return;
        Vector3 c = pullTowardCamera(fx, cam);
        double size = burstSize(fx) * FxTiming.burstScale(age);
        double thin = Math.pow(1 - Math.min(1, age / FxTiming.BURST_LIFE), 0.7);
        double base = screenAngle(fx, right, up);
        float f = (float) fade;
        for (ImpactPattern.Spike s : fx.spikes) {
            double ang = base + s.angle();
            spike(vc, pose, c, right, up, cam, ang, s.length() * size, s.halfWidth() * size * thin, RED[0] * f, RED[1] * f, RED[2] * f, 1);
            spike(vc, pose, c, right, up, cam, ang, s.length() * size * 0.85, s.halfWidth() * size * thin * 0.35, f, f, f, 1);
        }
    }

    private static void drawFlash(VertexConsumer vc, PoseStack.Pose pose, Effect fx, double age, Vec3 cam,
                                  Vector3 right, Vector3 up) {
        double life = 3;
        if (age >= life || fx.secondary) return;
        double k = age / life;
        float i = (float) ((1 - k) * (1 - k));
        Vector3 c = pullTowardCamera(fx, cam);
        double rad = burstSize(fx) * 0.55 * (1 + k);
        sprite(vc, pose, c, right, up, cam, rad, i, i, i, 1);
        sprite(vc, pose, c, right, up, cam, rad * 1.8, RED[0] * i * 0.8f, RED[1] * i * 0.8f, RED[2] * i * 0.8f, 1);
    }

    /** A sharp diamond from the centre outwards along screen angle {@code ang}. */
    private static void spike(VertexConsumer vc, PoseStack.Pose pose, Vector3 c, Vector3 right, Vector3 up, Vec3 cam,
                              double ang, double length, double halfWidth, float r, float g, float b, float a) {
        Vector3 dir = right.scale(Math.cos(ang)).add(up.scale(Math.sin(ang)));
        Vector3 perp = right.scale(-Math.sin(ang)).add(up.scale(Math.cos(ang)));
        Vector3 back = c.sub(dir.scale(length * 0.05));
        Vector3 s1 = c.add(dir.scale(length * 0.18)).add(perp.scale(halfWidth));
        Vector3 tip = c.add(dir.scale(length));
        Vector3 s2 = c.add(dir.scale(length * 0.18)).sub(perp.scale(halfWidth));
        // u runs across the spike so the texture's soft edges taper it.
        quadUv(vc, pose, cam, back, s1, tip, s2, new float[]{0.5f, 0f, 0.5f, 1f}, new float[]{0, 0.5f, 1, 0.5f}, r, g, b, a);
    }

    // ---------------------------------------------------------------- sparks and smoke

    /** Draws every {@code stride}-th spark. */
    private static void drawSparks(VertexConsumer vc, PoseStack.Pose pose, Effect fx, float partial, Vec3 cam, int stride) {
        for (int i = 0; i < fx.sparks.size(); i += stride) {
            Particle s = fx.sparks.get(i);
            if (s.age >= s.life) continue;
            double x = s.px + (s.x - s.px) * partial, y = s.py + (s.y - s.py) * partial, z = s.pz + (s.z - s.pz) * partial;
            Vector3 head = new Vector3(x, y, z);
            Vector3 tail = head.sub(new Vector3(s.vx, s.vy, s.vz).scale(0.05));
            Vector3 dir = head.sub(tail);
            Vector3 toCam = new Vector3(cam.x - x, cam.y - y, cam.z - z);
            Vector3 side = dir.cross(toCam);
            if (side.length() < 1e-6) continue;
            side = side.normalize().scale(0.035);
            float k = (float) (1 - s.age / s.life);
            quad(vc, pose, cam, tail.add(side), tail.sub(side), head.sub(side), head.add(side), 0, 1, 0, 1,
                    RED[0] * k, RED[1] * k + 0.15f * k * k, RED[2] * k + 0.15f * k * k, 1);
        }
    }

    private static void drawSmoke(VertexConsumer vc, PoseStack.Pose pose, Effect fx, float partial, Vec3 cam,
                                  Vector3 right, Vector3 up) {
        for (Particle p : fx.puffs) {
            if (p.age >= p.life) continue;
            double k = (p.age + partial) / p.life;
            double inFade = Math.min(1, (p.age + partial) / 3);
            float a = (float) (0.28 * Math.pow(1 - k, 1.5) * inFade);
            Vector3 c = new Vector3(p.px + (p.x - p.px) * partial, p.py + (p.y - p.py) * partial, p.pz + (p.z - p.pz) * partial);
            sprite(vc, pose, c, right, up, cam, 0.25 + 0.55 * k, 0.75f, 0.06f, 0.08f, a);
        }
    }

    // ---------------------------------------------------------------- primitives

    private static void sprite(VertexConsumer vc, PoseStack.Pose pose, Vector3 c, Vector3 right, Vector3 up, Vec3 cam,
                               double rad, float r, float g, float b, float a) {
        Vector3 rx = right.scale(rad), uy = up.scale(rad);
        quad(vc, pose, cam, c.sub(rx).sub(uy), c.add(rx).sub(uy), c.add(rx).add(uy), c.sub(rx).add(uy), 0, 1, 1, 0, r, g, b, a);
    }

    /** Quad p0..p3 with u0/u1 across (p0,p3 at u0; p1,p2 at u1) and v0/v1 along; both windings. */
    private static void quad(VertexConsumer vc, PoseStack.Pose pose, Vec3 cam, Vector3 p0, Vector3 p1, Vector3 p2, Vector3 p3,
                             float u0, float u1, float v0, float v1, float r, float g, float b, float a) {
        quadUv(vc, pose, cam, p0, p1, p2, p3, new float[]{u0, u1, u1, u0}, new float[]{v0, v0, v1, v1}, r, g, b, a);
    }

    private static void quadUv(VertexConsumer vc, PoseStack.Pose pose, Vec3 cam, Vector3 p0, Vector3 p1, Vector3 p2, Vector3 p3,
                               float[] us, float[] vs, float r, float g, float b, float a) {
        Vector3[] ps = {p0, p1, p2, p3};
        for (int i = 0; i < 4; i++) vertex(vc, pose, cam, ps[i], us[i], vs[i], r, g, b, a);
        for (int i = 3; i >= 0; i--) vertex(vc, pose, cam, ps[i], us[i], vs[i], r, g, b, a);
    }

    private static void vertex(VertexConsumer vc, PoseStack.Pose pose, Vec3 cam, Vector3 p, float u, float v,
                               float r, float g, float b, float a) {
        vc.addVertex(pose, (float) (p.x() - cam.x), (float) (p.y() - cam.y), (float) (p.z() - cam.z))
                .setColor(r, g, b, a)
                .setUv(u, v)
                .setOverlay(OverlayTexture.NO_OVERLAY)
                .setLight(LightTexture.FULL_BRIGHT)
                .setNormal(pose, 0, 1, 0);
    }
}
