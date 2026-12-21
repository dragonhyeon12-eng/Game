package dev.physicssaber.core.geometry;

import java.util.HashMap;
import java.util.Map;

/** Topology checks for closed (watertight) oriented meshes. */
public final class MeshValidation {
    private MeshValidation() {}

    /**
     * A mesh is closed and consistently oriented when every directed edge (a to b) is matched by
     * exactly as many opposite edges (b to a).
     */
    public static boolean isClosedManifold(TriMesh mesh) {
        Map<Long, Integer> count = new HashMap<>();
        for (int t = 0; t < mesh.triangleCount(); t++) {
            for (int c = 0; c < 3; c++) {
                long a = mesh.index(t, c), b = mesh.index(t, (c + 1) % 3);
                count.merge((a << 32) | b, 1, Integer::sum);
            }
        }
        for (Map.Entry<Long, Integer> e : count.entrySet()) {
            long a = e.getKey() >>> 32, b = e.getKey() & 0xFFFFFFFFL;
            if (!e.getValue().equals(count.getOrDefault((b << 32) | a, 0))) return false;
        }
        return true;
    }
}
