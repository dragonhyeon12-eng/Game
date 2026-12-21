package dev.physicssaber.lab;

import com.mojang.brigadier.CommandDispatcher;
import com.mojang.brigadier.arguments.DoubleArgumentType;
import com.mojang.brigadier.arguments.IntegerArgumentType;
import com.mojang.brigadier.context.CommandContext;
import dev.physicssaber.core.geometry.Plane;
import dev.physicssaber.core.geometry.TestShapes;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.entity.FragmentEntity;
import dev.physicssaber.server.ServerPhysics;
import net.minecraft.commands.CommandBuildContext;
import net.minecraft.commands.CommandSourceStack;
import net.minecraft.commands.Commands;
import net.minecraft.commands.arguments.blocks.BlockStateArgument;
import net.minecraft.network.chat.Component;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.util.RandomSource;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.Vec3;
import net.neoforged.neoforge.event.RegisterCommandsEvent;

import java.util.Comparator;
import java.util.Optional;

/**
 * {@code /saberlab} - geometry laboratory commands (operator level 2).
 * <pre>
 * /saberlab spawn [size] [block]          test cube in front of you (persistent until cut)
 * /saberlab ushape [block]                U-shaped test body (connected-component demo)
 * /saberlab demo [cuts] [block]           spawn a cube and immediately cut it N times at random angles
 * /saberlab cut [angle]                   slice along your view; angle rotates the blade about the view axis
 * /saberlab cutplane nx ny nz [offset]    cut the nearest fragment by an arbitrary world-space plane through its centre
 * /saberlab clear                         remove all fragments in this dimension
 * /saberlab info                          physics statistics
 * </pre>
 */
public final class LabCommands {
    private LabCommands() {}

    public static void onRegisterCommands(RegisterCommandsEvent event) {
        register(event.getDispatcher(), event.getBuildContext());
    }

    private static void register(CommandDispatcher<CommandSourceStack> d, CommandBuildContext ctx) {
        d.register(Commands.literal("saberlab").requires(s -> s.hasPermission(2))
                .then(Commands.literal("spawn")
                        .executes(c -> spawn(c, 1.0, Blocks.STONE.defaultBlockState()))
                        .then(Commands.argument("size", DoubleArgumentType.doubleArg(0.2, 4.0))
                                .executes(c -> spawn(c, DoubleArgumentType.getDouble(c, "size"), Blocks.STONE.defaultBlockState()))
                                .then(Commands.argument("block", BlockStateArgument.block(ctx))
                                        .executes(c -> spawn(c, DoubleArgumentType.getDouble(c, "size"),
                                                BlockStateArgument.getBlock(c, "block").getState())))))
                .then(Commands.literal("ushape")
                        .executes(c -> ushape(c, Blocks.STONE_BRICKS.defaultBlockState()))
                        .then(Commands.argument("block", BlockStateArgument.block(ctx))
                                .executes(c -> ushape(c, BlockStateArgument.getBlock(c, "block").getState()))))
                .then(Commands.literal("demo")
                        .executes(c -> demo(c, 3, Blocks.STONE.defaultBlockState()))
                        .then(Commands.argument("cuts", IntegerArgumentType.integer(1, 6))
                                .executes(c -> demo(c, IntegerArgumentType.getInteger(c, "cuts"), Blocks.STONE.defaultBlockState()))
                                .then(Commands.argument("block", BlockStateArgument.block(ctx))
                                        .executes(c -> demo(c, IntegerArgumentType.getInteger(c, "cuts"),
                                                BlockStateArgument.getBlock(c, "block").getState())))))
                .then(Commands.literal("cut")
                        .executes(c -> viewCut(c, 0))
                        .then(Commands.argument("angle", DoubleArgumentType.doubleArg(-360, 360))
                                .executes(c -> viewCut(c, DoubleArgumentType.getDouble(c, "angle")))))
                .then(Commands.literal("cutplane")
                        .then(Commands.argument("nx", DoubleArgumentType.doubleArg())
                                .then(Commands.argument("ny", DoubleArgumentType.doubleArg())
                                        .then(Commands.argument("nz", DoubleArgumentType.doubleArg())
                                                .executes(c -> planeCut(c, 0))
                                                .then(Commands.argument("offset", DoubleArgumentType.doubleArg(-8, 8))
                                                        .executes(c -> planeCut(c, DoubleArgumentType.getDouble(c, "offset"))))))))
                .then(Commands.literal("clear").executes(LabCommands::clear))
                .then(Commands.literal("info").executes(LabCommands::info)));
    }

    private static Vec3 inFront(CommandSourceStack s, double distance, double up) {
        Vec3 look = s.getEntity() != null ? s.getEntity().getLookAngle() : new Vec3(0, 0, 1);
        Vec3 flat = new Vec3(look.x, 0, look.z);
        flat = flat.lengthSqr() < 1e-6 ? new Vec3(0, 0, 1) : flat.normalize();
        Vec3 eye = s.getEntity() != null ? s.getEntity().getEyePosition() : s.getPosition();
        return eye.add(flat.scale(distance)).add(0, up, 0);
    }

    private static int spawn(CommandContext<CommandSourceStack> c, double size, BlockState material) {
        CommandSourceStack s = c.getSource();
        LabOps.spawnShape(s.getLevel(), LabOps.labCube(size), inFront(s, 1.5 + size, 0.5), material, Quaternion.IDENTITY, true);
        s.sendSuccess(() -> Component.literal(String.format("Spawned %.2f test cube (%s)", size, material.getBlock().getName().getString())), true);
        return 1;
    }

    private static int ushape(CommandContext<CommandSourceStack> c, BlockState material) {
        CommandSourceStack s = c.getSource();
        LabOps.spawnShape(s.getLevel(), TestShapes.uShape(0.5), inFront(s, 2.5, 0.5), material, Quaternion.IDENTITY, true);
        s.sendSuccess(() -> Component.literal("Spawned U-shape. Try: /saberlab cut 90 (horizontal slice through the arms)"), true);
        return 1;
    }

    private static int demo(CommandContext<CommandSourceStack> c, int cuts, BlockState material) {
        CommandSourceStack s = c.getSource();
        ServerLevel level = s.getLevel();
        Vec3 center = inFront(s, 3.0, 1.0);
        FragmentEntity cube = LabOps.spawnShape(level, LabOps.labCube(1), center, material, Quaternion.IDENTITY, true);
        RandomSource rnd = level.getRandom();
        int pieces = 1;
        for (int i = 0; i < cuts; i++) {
            Vector3 n = new Vector3(rnd.nextGaussian(), rnd.nextGaussian(), rnd.nextGaussian());
            if (n.lengthSquared() < 1e-6) n = Vector3.UNIT_Y;
            Vector3 through = new Vector3(center.x, center.y, center.z).add(rnd.nextGaussian() * 0.08, rnd.nextGaussian() * 0.08, rnd.nextGaussian() * 0.08);
            Plane plane = Plane.throughPoint(n, through);
            double reach = 2.0;
            LabOps.CutReport r = LabOps.cut(level, plane, f -> f.position().distanceTo(center) < reach);
            pieces += r.pieces().size() - r.fragmentsCut();
        }
        int total = pieces;
        s.sendSuccess(() -> Component.literal("Demo: cube cut " + cuts + " times into " + total + " rigid bodies"), true);
        return total;
    }

    private static int viewCut(CommandContext<CommandSourceStack> c, double angle) {
        CommandSourceStack s = c.getSource();
        if (s.getEntity() == null) {
            s.sendFailure(Component.literal("Must be run by an entity"));
            return 0;
        }
        Vec3 eye = s.getEntity().getEyePosition();
        Vec3 look = s.getEntity().getLookAngle();
        Plane plane = LabOps.viewSlicePlane(eye, look, angle);
        // Only fragments in front of the viewer, within reach.
        LabOps.CutReport r = LabOps.cut(s.getLevel(), plane, f -> {
            Vec3 to = f.position().subtract(eye);
            double along = to.dot(look);
            return along > 0 && along < 10 && to.lengthSqr() < 144;
        });
        s.sendSuccess(() -> Component.literal("Cut " + r.fragmentsCut() + " fragment(s) into " + r.pieces().size() + " piece(s)"), true);
        return r.pieces().size();
    }

    private static int planeCut(CommandContext<CommandSourceStack> c, double offset) {
        CommandSourceStack s = c.getSource();
        Vector3 n = new Vector3(DoubleArgumentType.getDouble(c, "nx"), DoubleArgumentType.getDouble(c, "ny"), DoubleArgumentType.getDouble(c, "nz"));
        if (n.lengthSquared() < 1e-12) {
            s.sendFailure(Component.literal("Normal must be non-zero"));
            return 0;
        }
        Vec3 from = s.getPosition();
        Optional<FragmentEntity> nearest = ServerPhysics.get(s.getLevel()).fragments().stream()
                .filter(f -> f.position().distanceToSqr(from) < 400)
                .min(Comparator.comparingDouble(f -> f.position().distanceToSqr(from)));
        if (nearest.isEmpty()) {
            s.sendFailure(Component.literal("No fragment within 20 blocks"));
            return 0;
        }
        FragmentEntity target = nearest.get();
        Vec3 p = target.position();
        Plane plane = Plane.throughPoint(n, new Vector3(p.x, p.y, p.z).addScaled(n.normalize(), offset));
        LabOps.CutReport r = LabOps.cut(s.getLevel(), plane, f -> f == target);
        s.sendSuccess(() -> Component.literal("Plane cut produced " + r.pieces().size() + " piece(s)"), true);
        return r.pieces().size();
    }

    private static int clear(CommandContext<CommandSourceStack> c) {
        int n = 0;
        for (FragmentEntity f : ServerPhysics.get(c.getSource().getLevel()).fragments()) {
            f.discard();
            n++;
        }
        int total = n;
        c.getSource().sendSuccess(() -> Component.literal("Removed " + total + " fragment(s)"), true);
        return n;
    }

    private static int info(CommandContext<CommandSourceStack> c) {
        ServerPhysics p = ServerPhysics.get(c.getSource().getLevel());
        double hottest = 0;
        for (FragmentEntity f : p.fragments()) hottest = Math.max(hottest, f.maxHeat());
        double h = hottest;
        c.getSource().sendSuccess(() -> Component.literal(String.format("Fragments: %d (%d awake), hottest surface %.0f%%",
                p.bodyCount(), p.awakeCount(), h * 100)), false);
        return p.bodyCount();
    }
}
