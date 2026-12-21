package dev.physicssaber.core.fx;

/**
 * Timing of the cut effects, in game ticks since the cut. The impact is front-loaded: everything is
 * at full strength on the first frames, the way an anime impact frame holds for a beat, and then
 * clears quickly so the cut itself stays readable.
 */
public final class FxTiming {
    /** The slash trail draws along its length over this many ticks... */
    public static final double SLASH_DRAW = 1.5;
    /** ...and is gone after this many. */
    public static final double SLASH_LIFE = 10;
    public static final double BURST_LIFE = 7;
    /** Full-screen impact frame: held at full strength, then a short fade. */
    public static final double SCREEN_HOLD = 1.0;
    public static final double SCREEN_LIFE = 3.0;

    private FxTiming() {}

    /** Fraction (0..1) of the slash length drawn so far. */
    public static double slashReveal(double age) {
        return clamp01(age / SLASH_DRAW);
    }

    /** Slash brightness: full while drawing, then eases out. */
    public static double slashFade(double age) {
        if (age < 0 || age >= SLASH_LIFE) return 0;
        if (age <= SLASH_DRAW) return 1;
        double k = (age - SLASH_DRAW) / (SLASH_LIFE - SLASH_DRAW);
        return Math.pow(1 - k, 1.3);
    }

    /** Starburst brightness: a hard flash for a quarter of its life, then decays. */
    public static double burstFade(double age) {
        if (age < 0 || age >= BURST_LIFE) return 0;
        double k = age / BURST_LIFE;
        return k < 0.25 ? 1 : Math.pow((1 - k) / 0.75, 1.5);
    }

    /** Starburst scale: the spikes shoot out fast and keep extending slightly. */
    public static double burstScale(double age) {
        double k = clamp01(age / BURST_LIFE);
        return 0.7 + 0.5 * Math.sqrt(k);
    }

    /** Screen impact frame strength. */
    public static double screenFade(double age) {
        if (age < 0 || age >= SCREEN_LIFE) return 0;
        if (age <= SCREEN_HOLD) return 1;
        return 1 - (age - SCREEN_HOLD) / (SCREEN_LIFE - SCREEN_HOLD);
    }

    private static double clamp01(double v) {
        return v < 0 ? 0 : (v > 1 ? 1 : v);
    }
}
