package dev.physicssaber.core.fx;

/**
 * Playback of a hand-drawn sprite-sheet animation (a strip of equally sized frames) and the
 * rotation that lines a sprite up with the cut as seen on screen.
 *
 * @param frames frame count of the strip
 * @param life   ticks the whole strip plays for; frames are evenly spaced over it
 */
public record Flipbook(int frames, double life) {
    /** Impact flash ring. */
    public static final Flipbook FLASH = new Flipbook(8, 7);
    /** Starburst (cross and diagonal variants): pops, holds, fades. */
    public static final Flipbook BURST = new Flipbook(8, 8);
    /** Thin cut line: its first frame is blank, so it lands a moment after the burst. */
    public static final Flipbook SLASH_LINE = new Flipbook(8, 8);
    /** Crescent slash trail. */
    public static final Flipbook CRESCENT = new Flipbook(8, 10);
    /** Spark spray. */
    public static final Flipbook SPARKS = new Flipbook(8, 10);

    public Flipbook {
        if (frames < 1 || life <= 0) throw new IllegalArgumentException("frames >= 1 and life > 0");
    }

    /** Frame shown {@code age} ticks after the start, or -1 before the start and after the end. */
    public int frameAt(double age) {
        if (age < 0 || age >= life) return -1;
        return Math.min(frames - 1, (int) Math.floor(age / life * frames));
    }

    /**
     * Rotation (radians) that turns a sprite whose main line is drawn at {@code baseAngle} so that
     * it runs along {@code targetAngle}. Sprites of lines look the same turned half a turn, so with
     * {@code halfTurnSymmetric} the smaller of the two rotations is taken, which keeps the drawing
     * as close to the way the artist drew it (ink accents on top) as the target allows.
     */
    public static double alignRotation(double targetAngle, double baseAngle, boolean halfTurnSymmetric) {
        return wrap(targetAngle - baseAngle, halfTurnSymmetric ? Math.PI : 2 * Math.PI);
    }

    /**
     * Whether a cut line at {@code angle} (radians on screen) is near horizontal or vertical,
     * where a cross-shaped starburst reads best; diagonal cuts get the diagonal burst.
     */
    public static boolean prefersCross(double angle) {
        double a = Math.abs(wrap(angle, Math.PI / 2)); // distance to the nearest axis
        return a <= Math.toRadians(22.5);
    }

    /** {@code value} wrapped into [-period/2, period/2). */
    static double wrap(double value, double period) {
        double r = (value + period / 2) % period;
        if (r < 0) r += period;
        return r - period / 2;
    }
}
