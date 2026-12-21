package dev.physicssaber.core.geometry;

/**
 * Per-triangle surface identifiers.
 * <ul>
 *   <li>{@code 0..5}: original block faces, in Minecraft {@code Direction} ordinal order
 *       (DOWN, UP, NORTH, SOUTH, WEST, EAST). The material layer maps these to textures.</li>
 *   <li>{@code >= CUT_BASE}: surfaces exposed by a cut. {@code id - CUT_BASE} is the cut serial,
 *       which the thermal layer maps to the cut's creation time.</li>
 * </ul>
 */
public final class SurfaceIds {
    public static final int DOWN = 0, UP = 1, NORTH = 2, SOUTH = 3, WEST = 4, EAST = 5;
    public static final int CUT_BASE = 1 << 20;

    private SurfaceIds() {}

    public static boolean isCut(int surface) { return surface >= CUT_BASE; }

    public static int cut(int serial) { return CUT_BASE + serial; }

    public static int cutSerial(int surface) { return surface - CUT_BASE; }
}
