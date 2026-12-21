package dev.physicssaber.config;

import dev.physicssaber.core.fragment.LifetimePolicy;
import net.neoforged.neoforge.common.ModConfigSpec;

/** Server-side configuration (the server owns physics, thermal state and lifetimes). */
public final class SaberConfig {
    public static final ModConfigSpec SPEC;

    public static final ModConfigSpec.DoubleValue GRAVITY;
    public static final ModConfigSpec.IntValue SUBSTEPS;
    public static final ModConfigSpec.IntValue SOLVER_ITERATIONS;
    public static final ModConfigSpec.DoubleValue DENSITY;
    public static final ModConfigSpec.DoubleValue FRICTION;
    public static final ModConfigSpec.DoubleValue RESTITUTION;

    public static final ModConfigSpec.DoubleValue MIN_FRAGMENT_VOLUME;
    public static final ModConfigSpec.DoubleValue SEPARATION_SPEED;
    public static final ModConfigSpec.IntValue MAX_FRAGMENTS_PER_LEVEL;

    public static final ModConfigSpec.DoubleValue COOL_SECONDS;

    public static final ModConfigSpec.DoubleValue SMALL_MAX_VOLUME;
    public static final ModConfigSpec.DoubleValue MEDIUM_MAX_VOLUME;
    public static final ModConfigSpec.DoubleValue LARGE_MAX_VOLUME;
    public static final ModConfigSpec.IntValue SMALL_SECONDS;
    public static final ModConfigSpec.IntValue MEDIUM_SECONDS;
    public static final ModConfigSpec.IntValue LARGE_SECONDS;
    public static final ModConfigSpec.IntValue HUGE_SECONDS;

    static {
        ModConfigSpec.Builder b = new ModConfigSpec.Builder();
        b.comment("Rigid-body simulation (units: blocks = metres, seconds)").push("physics");
        GRAVITY = b.comment("Downward gravitational acceleration").defineInRange("gravity", 9.81, 0.0, 100.0);
        SUBSTEPS = b.comment("Physics sub-steps per server tick").defineInRange("substeps", 4, 1, 16);
        SOLVER_ITERATIONS = b.comment("Contact solver velocity iterations per sub-step").defineInRange("solverIterations", 10, 1, 50);
        DENSITY = b.comment("Fragment density in kg per cubic block").defineInRange("density", 2000.0, 1.0, 100000.0);
        FRICTION = b.comment("Coulomb friction coefficient of fragments").defineInRange("friction", 0.6, 0.0, 2.0);
        RESTITUTION = b.comment("Bounciness of fragments (0 = none, 1 = perfectly elastic)").defineInRange("restitution", 0.15, 0.0, 1.0);
        b.pop();

        b.comment("Fragment creation").push("fragments");
        MIN_FRAGMENT_VOLUME = b.comment("Pieces smaller than this (cubic blocks) are not simulated").defineInRange("minVolume", 0.0005, 0.0, 1.0);
        SEPARATION_SPEED = b.comment("Speed (blocks/s) at which the two sides of a cut are pushed apart").defineInRange("separationSpeed", 0.6, 0.0, 20.0);
        MAX_FRAGMENTS_PER_LEVEL = b.comment("Hard cap on simulated fragments per dimension").defineInRange("maxFragmentsPerLevel", 256, 1, 10000);
        b.pop();

        b.comment("Thermal surfaces").push("thermal");
        COOL_SECONDS = b.comment("Seconds for a fresh cut surface to cool from red-hot to black").defineInRange("coolSeconds", 6.5, 0.5, 120.0);
        b.pop();

        LifetimePolicy d = LifetimePolicy.DEFAULT;
        b.comment("Fragment lifetimes by volume class; lifetime starts at fragment creation. 0 = never expire.").push("lifetime");
        SMALL_MAX_VOLUME = b.comment("Upper volume bound of 'small' fragments").defineInRange("smallMaxVolume", d.smallMaxVolume(), 0.0, 1000.0);
        MEDIUM_MAX_VOLUME = b.comment("Upper volume bound of 'medium' fragments").defineInRange("mediumMaxVolume", d.mediumMaxVolume(), 0.0, 1000.0);
        LARGE_MAX_VOLUME = b.comment("Upper volume bound of 'large' fragments; above is 'huge'").defineInRange("largeMaxVolume", d.largeMaxVolume(), 0.0, 100000.0);
        SMALL_SECONDS = b.defineInRange("smallSeconds", d.smallTicks() / 20, 0, 86400);
        MEDIUM_SECONDS = b.defineInRange("mediumSeconds", d.mediumTicks() / 20, 0, 86400);
        LARGE_SECONDS = b.defineInRange("largeSeconds", d.largeTicks() / 20, 0, 86400);
        HUGE_SECONDS = b.comment("Lifetime of extremely large fragments").defineInRange("hugeSeconds", d.hugeTicks() / 20, 0, 86400);
        b.pop();
        SPEC = b.build();
    }

    private SaberConfig() {}

    public static LifetimePolicy lifetimePolicy() {
        return new LifetimePolicy(SMALL_MAX_VOLUME.get(), MEDIUM_MAX_VOLUME.get(), LARGE_MAX_VOLUME.get(),
                SMALL_SECONDS.get() * 20, MEDIUM_SECONDS.get() * 20, LARGE_SECONDS.get() * 20, HUGE_SECONDS.get() * 20);
    }
}
