package dev.physicssaber.core.visibility;

/**
 * A stretch {@code [tIn, tOut]} of a ray that runs through solid geometry.
 *
 * @param kind  what the solid is (see the constants)
 * @param owner the thing hit (a fragment, a block position...), or null; used to report hits
 */
public record SolidInterval(double tIn, double tOut, int kind, Object owner) {
    /** Geometry the blade can cut: ordinary blocks and fragments. */
    public static final int CUTTABLE = 0;
    /** Solid geometry the blade cannot cut (block entities, bedrock...): stops the blade. */
    public static final int OBSTACLE = 1;
}
