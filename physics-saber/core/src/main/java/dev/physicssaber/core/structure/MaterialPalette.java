package dev.physicssaber.core.structure;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Maps the material ids of a {@link BlockSource} (block state ids in the game) to the small palette
 * indices stored in {@link dev.physicssaber.core.geometry.SurfaceIds}. One palette per fragment.
 */
public final class MaterialPalette {
    private final Map<Integer, Integer> index = new HashMap<>();
    private final List<Integer> materials = new ArrayList<>();

    public int indexOf(int material) {
        return index.computeIfAbsent(material, m -> {
            materials.add(m);
            return materials.size() - 1;
        });
    }

    public int size() { return materials.size(); }

    public int material(int paletteIndex) { return materials.get(paletteIndex); }

    public int[] materials() { return materials.stream().mapToInt(Integer::intValue).toArray(); }
}
