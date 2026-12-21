package dev.physicssaber.core.fragment;

/**
 * Lifetime classes by fragment volume (cubic blocks). Lifetime starts when the fragment is created.
 * Defaults follow the design targets: small ~10 s, medium ~60 s, large several minutes, and a
 * configurable value for extremely large fragments ({@code <= 0} means never expire).
 */
public record LifetimePolicy(double smallMaxVolume, double mediumMaxVolume, double largeMaxVolume,
                             int smallTicks, int mediumTicks, int largeTicks, int hugeTicks) {
    public static final LifetimePolicy DEFAULT = new LifetimePolicy(
            0.05, 0.4, 8.0,
            10 * 20, 60 * 20, 5 * 60 * 20, 15 * 60 * 20);

    public enum SizeClass { SMALL, MEDIUM, LARGE, HUGE }

    public SizeClass classify(double volume) {
        if (volume <= smallMaxVolume) return SizeClass.SMALL;
        if (volume <= mediumMaxVolume) return SizeClass.MEDIUM;
        if (volume <= largeMaxVolume) return SizeClass.LARGE;
        return SizeClass.HUGE;
    }

    /** Lifetime in ticks; {@code <= 0} means infinite. */
    public int lifetimeTicks(double volume) {
        return switch (classify(volume)) {
            case SMALL -> smallTicks;
            case MEDIUM -> mediumTicks;
            case LARGE -> largeTicks;
            case HUGE -> hugeTicks;
        };
    }
}
