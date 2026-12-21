package dev.physicssaber.core.geometry;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Splits a mesh into its connected components. Triangles are connected when they share a vertex
 * index; the slicer shares cut vertices between side faces and caps, so each closed piece of a
 * cut ends up as exactly one component.
 */
public final class ConnectedComponents {
    private ConnectedComponents() {}

    public static List<TriMesh> split(TriMesh mesh) {
        if (mesh.isEmpty()) return List.of();
        int[] parent = new int[mesh.vertexCount()];
        for (int i = 0; i < parent.length; i++) parent[i] = i;
        for (int t = 0; t < mesh.triangleCount(); t++) {
            int a = mesh.index(t, 0);
            union(parent, a, mesh.index(t, 1));
            union(parent, a, mesh.index(t, 2));
        }
        Map<Integer, List<Integer>> groups = new HashMap<>();
        List<Integer> order = new ArrayList<>();
        for (int t = 0; t < mesh.triangleCount(); t++) {
            int root = find(parent, mesh.index(t, 0));
            List<Integer> g = groups.get(root);
            if (g == null) {
                g = new ArrayList<>();
                groups.put(root, g);
                order.add(root);
            }
            g.add(t);
        }
        List<TriMesh> result = new ArrayList<>(order.size());
        for (int root : order) {
            List<Integer> g = groups.get(root);
            int[] tris = new int[g.size()];
            for (int i = 0; i < tris.length; i++) tris[i] = g.get(i);
            result.add(mesh.subset(tris));
        }
        return result;
    }

    private static int find(int[] p, int x) {
        while (p[x] != x) {
            p[x] = p[p[x]];
            x = p[x];
        }
        return x;
    }

    private static void union(int[] p, int a, int b) {
        int ra = find(p, a), rb = find(p, b);
        if (ra != rb) p[ra] = rb;
    }
}
