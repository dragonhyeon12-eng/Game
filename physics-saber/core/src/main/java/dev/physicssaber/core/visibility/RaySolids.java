package dev.physicssaber.core.visibility;

import dev.physicssaber.core.math.Vector3;

import java.util.List;

/**
 * Source of exact ray/solid intersections for visibility tests: implemented over block boxes and
 * fragment meshes by the game adapter, and over test fixtures in unit tests.
 */
public interface RaySolids {
    /**
     * Appends every solid stretch of the ray {@code origin + t * dir}, {@code 0 <= t <= maxT}
     * ({@code dir} is a unit vector), in any order. Stretches may overlap or touch.
     */
    void collect(Vector3 origin, Vector3 dir, double maxT, List<SolidInterval> out);
}
