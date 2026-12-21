package dev.physicssaber.core.visibility;

import dev.physicssaber.core.math.Vector3;

/**
 * A stretch {@code [tIn, tOut]} of a ray that runs through solid geometry.
 *
 * @param kind     what the solid is (see the constants)
 * @param owner    the thing hit (a fragment, a block position...), or null; used to report hits
 * @param normalIn outward unit normal of the surface the ray enters through, or null when the ray
 *                 starts inside the solid or the normal is unknown
 */
public record SolidInterval(double tIn, double tOut, int kind, Object owner, Vector3 normalIn) {
    /** Geometry the blade can cut: ordinary blocks and fragments. */
    public static final int CUTTABLE = 0;
    /** Solid geometry the blade cannot cut (block entities, bedrock...): stops the blade. */
    public static final int OBSTACLE = 1;

    public SolidInterval(double tIn, double tOut, int kind, Object owner) {
        this(tIn, tOut, kind, owner, null);
    }
}
