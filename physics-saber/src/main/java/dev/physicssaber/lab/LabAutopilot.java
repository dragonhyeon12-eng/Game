package dev.physicssaber.lab;

import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.core.geometry.MassProperties;
import dev.physicssaber.core.geometry.Plane;
import dev.physicssaber.core.geometry.TestShapes;
import dev.physicssaber.core.geometry.TriMesh;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.entity.FragmentEntity;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.level.GameRules;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.phys.Vec3;
import net.neoforged.neoforge.common.NeoForge;
import net.neoforged.neoforge.event.entity.player.PlayerEvent;
import net.neoforged.neoforge.event.tick.ServerTickEvent;

/**
 * Development-only scripted scene for automated visual checks (enabled with
 * {@code -Dphysicssaber.autopilot=true}, see the {@code labClient} run). When the first player
 * joins, it stages several lab specimens in front of them and cuts them.
 */
public final class LabAutopilot {
    public static final String PROPERTY = "physicssaber.autopilot";
    private static ServerPlayer player;
    private static int ticks = -1;

    private LabAutopilot() {}

    public static void registerIfEnabled() {
        if (!Boolean.getBoolean(PROPERTY)) return;
        PhysicsSaber.LOGGER.info("Physics Saber lab autopilot enabled");
        NeoForge.EVENT_BUS.addListener((PlayerEvent.PlayerLoggedInEvent e) -> {
            if (e.getEntity() instanceof ServerPlayer p && player == null) {
                player = p;
                ticks = 0;
            }
        });
        NeoForge.EVENT_BUS.addListener((ServerTickEvent.Post e) -> {
            if (ticks < 0 || player == null) return;
            ticks++;
            ServerLevel level = player.serverLevel();
            if (ticks == 5) {
                level.setDayTime(Boolean.getBoolean(PROPERTY + ".night") ? 18000 : 6000);
                level.getGameRules().getRule(GameRules.RULE_DAYLIGHT).set(false, e.getServer());
                level.setWeatherParameters(6000, 0, false, false);
                player.teleportTo(level, 0.5, groundY(level) + 1.1, -3.2, 0f, 24f);
            }
            boolean fxScene = "fx".equals(System.getProperty(PROPERTY + ".scene"));
            if (ticks == 80) {
                if (fxScene) stageFxScene(level);
                else stageScene(level);
            }
            if (fxScene && ticks == 120) cutFxScene(level);
            if (ticks == 80 + 160) {
                for (FragmentEntity f : dev.physicssaber.server.ServerPhysics.get(level).fragments()) {
                    PhysicsSaber.LOGGER.info("Autopilot fragment id={} vol={} pos={} asleep={}", f.getId(),
                            String.format("%.4f", f.volume()), f.position(), f.body() != null && f.body().isSleeping());
                }
                for (net.minecraft.world.entity.Entity en : level.getAllEntities()) {
                    if (!(en instanceof FragmentEntity)) PhysicsSaber.LOGGER.info("Autopilot other entity {} at {}", en.getType(), en.position());
                }
            }
        });
    }

    private static double groundY(ServerLevel level) {
        int y = level.getHeight(net.minecraft.world.level.levelgen.Heightmap.Types.MOTION_BLOCKING, 0, 0);
        return y;
    }

    private static void stageScene(ServerLevel level) {
        double g = groundY(level);
        // 1. Stone cube, three random-angle cuts (fixed seed so the scene is reproducible).
        java.util.Random rnd = new java.util.Random(7);
        Vec3 c1 = new Vec3(-1.7, g + 1.0, 1.6);
        FragmentEntity stone = LabOps.spawnShape(level, LabOps.labCube(1), c1, Blocks.STONE.defaultBlockState(),
                Quaternion.fromAxisAngle(Vector3.UNIT_Y, 0.4), true);
        cutRandom(level, c1, rnd, 3, 1.5);
        // 2. Grass block cut once diagonally.
        Vec3 c2 = new Vec3(0.5, g + 0.9, 2.4);
        LabOps.spawnShape(level, LabOps.labCube(1), c2, Blocks.GRASS_BLOCK.defaultBlockState(), Quaternion.fromAxisAngle(Vector3.UNIT_Y, -0.25), true);
        LabOps.cut(level, Plane.throughPoint(new Vector3(1, 0.8, -0.3), new Vector3(c2.x, c2.y, c2.z)), f -> f.position().distanceTo(c2) < 1.2);
        // 3. U-shape of stone bricks sliced horizontally through its arms.
        TriMesh u = TestShapes.uShape(0.5);
        double comY = MassProperties.of(u).centroid().y();
        Vec3 c3 = new Vec3(2.6, g + comY + 0.02, 1.4);
        LabOps.spawnShape(level, u, c3, Blocks.STONE_BRICKS.defaultBlockState(), Quaternion.fromAxisAngle(Vector3.UNIT_Y, -0.5), true);
        LabOps.cut(level, new Plane(new Vector3(0.05, 1, 0), c3.y + (1.05 - comY)), f -> f.position().distanceTo(c3) < 1.5);
        // 4. Oak planks cube cut twice.
        Vec3 c4 = new Vec3(0.6, g + 1.2, 4.6);
        LabOps.spawnShape(level, LabOps.labCube(1), c4, Blocks.OAK_PLANKS.defaultBlockState(), Quaternion.IDENTITY, true);
        cutRandom(level, c4, rnd, 2, 1.5);
        PhysicsSaber.LOGGER.info("Autopilot staged lab scene (stone fragment alive: {})", !stone.isRemoved());
    }

    private static final Vec3 FX_CUBE = new Vec3(0.5, 0, 0.9);

    /** Effects showcase: one stone cube in front of the camera, cut once diagonally a couple of seconds later. */
    private static void stageFxScene(ServerLevel level) {
        Vec3 c = FX_CUBE.add(0, groundY(level) + 0.75, 0);
        LabOps.spawnShape(level, LabOps.labCube(1), c, Blocks.STONE.defaultBlockState(),
                Quaternion.fromAxisAngle(Vector3.UNIT_Y, 0.35), true);
    }

    private static void cutFxScene(ServerLevel level) {
        Vec3 c = FX_CUBE.add(0, groundY(level) + 0.75, 0);
        LabOps.cut(level, Plane.throughPoint(new Vector3(1, 0.9, -0.15), new Vector3(c.x, c.y + 0.05, c.z)),
                f -> f.position().distanceTo(c) < 1.2);
        PhysicsSaber.LOGGER.info("Autopilot cut the effects cube");
    }

    private static void cutRandom(ServerLevel level, Vec3 center, java.util.Random rnd, int cuts, double reach) {
        for (int i = 0; i < cuts; i++) {
            Vector3 n = new Vector3(rnd.nextGaussian(), rnd.nextGaussian() * 0.6, rnd.nextGaussian());
            LabOps.cut(level, Plane.throughPoint(n, new Vector3(center.x, center.y, center.z)), f -> f.position().distanceTo(center) < reach);
        }
    }

}
