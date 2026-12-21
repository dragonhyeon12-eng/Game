package dev.physicssaber.core.structure;

/**
 * Adapter from a world (or a test fixture) to structure geometry: one {@link BlockSample} per block
 * position. Implementations must be deterministic for the duration of one cut.
 */
@FunctionalInterface
public interface BlockSource {
    BlockSample sample(int x, int y, int z);
}
