package dev.physicssaber.core.collision;

import java.util.List;

/**
 * Immovable world geometry, expressed as axis-aligned boxes (Minecraft block collision shapes are
 * unions of boxes). Implemented by the Minecraft adapter and by test fixtures.
 */
public interface StaticWorld {
    /** Appends every collision box that intersects {@code region} to {@code out}. */
    void collectBoxes(Aabb region, List<Aabb> out);

    StaticWorld EMPTY = (region, out) -> {};
}
