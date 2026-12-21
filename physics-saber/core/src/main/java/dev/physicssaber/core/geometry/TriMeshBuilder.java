package dev.physicssaber.core.geometry;

import java.util.Arrays;
import java.util.HashMap;
import java.util.Map;

/** Growable builder for {@link TriMesh}; optionally welds vertices with identical (quantised) positions. */
public final class TriMeshBuilder {
    private double[] positions = new double[48];
    private int vertexCount;
    private int[] indices = new int[48];
    private float[] uvs = new float[96];
    private int[] surfaces = new int[16];
    private int triangleCount;
    private final Map<Long, Integer> weld; // null = no welding
    private final double weldQuantum;

    public TriMeshBuilder() { this(false); }

    public TriMeshBuilder(boolean weldVertices) {
        this.weld = weldVertices ? new HashMap<>() : null;
        this.weldQuantum = 1e-7;
    }

    public int vertexCount() { return vertexCount; }
    public int triangleCount() { return triangleCount; }

    public double x(int v) { return positions[v * 3]; }
    public double y(int v) { return positions[v * 3 + 1]; }
    public double z(int v) { return positions[v * 3 + 2]; }

    public int addVertex(double x, double y, double z) {
        if (weld != null) {
            long key = weldKey(x, y, z);
            Integer existing = weld.get(key);
            if (existing != null) return existing;
            int idx = appendVertex(x, y, z);
            weld.put(key, idx);
            return idx;
        }
        return appendVertex(x, y, z);
    }

    private long weldKey(double x, double y, double z) {
        long qx = Math.round(x / weldQuantum), qy = Math.round(y / weldQuantum), qz = Math.round(z / weldQuantum);
        long h = qx * 0x9E3779B97F4A7C15L;
        h ^= qy * 0xC2B2AE3D27D4EB4FL + (h << 6) + (h >>> 2);
        h ^= qz * 0x165667B19E3779F9L + (h << 6) + (h >>> 2);
        return h;
    }

    private int appendVertex(double x, double y, double z) {
        if ((vertexCount + 1) * 3 > positions.length) positions = Arrays.copyOf(positions, positions.length * 2);
        positions[vertexCount * 3] = x;
        positions[vertexCount * 3 + 1] = y;
        positions[vertexCount * 3 + 2] = z;
        return vertexCount++;
    }

    public void addTriangle(int a, int b, int c, float u0, float v0, float u1, float v1, float u2, float v2, int surface) {
        if ((triangleCount + 1) * 3 > indices.length) indices = Arrays.copyOf(indices, indices.length * 2);
        if ((triangleCount + 1) * 6 > uvs.length) uvs = Arrays.copyOf(uvs, uvs.length * 2);
        if (triangleCount + 1 > surfaces.length) surfaces = Arrays.copyOf(surfaces, surfaces.length * 2);
        int i = triangleCount * 3;
        indices[i] = a;
        indices[i + 1] = b;
        indices[i + 2] = c;
        int j = triangleCount * 6;
        uvs[j] = u0; uvs[j + 1] = v0; uvs[j + 2] = u1; uvs[j + 3] = v1; uvs[j + 4] = u2; uvs[j + 5] = v2;
        surfaces[triangleCount] = surface;
        triangleCount++;
    }

    public TriMesh build() {
        return new TriMesh(Arrays.copyOf(positions, vertexCount * 3), Arrays.copyOf(indices, triangleCount * 3),
                Arrays.copyOf(uvs, triangleCount * 6), Arrays.copyOf(surfaces, triangleCount));
    }
}
