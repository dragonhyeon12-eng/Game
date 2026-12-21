package dev.physicssaber.core.geometry;

import dev.physicssaber.core.math.Vector3;

import java.util.Arrays;

/**
 * Immutable indexed triangle mesh.
 * <p>
 * Positions are shared between triangles (welded) so that topology queries such as connected
 * components and manifold checks work by index. Texture coordinates and surface ids are stored per
 * triangle corner / per triangle, because a single position may belong to several faces with
 * different UVs (e.g. a cube corner).
 */
public final class TriMesh {
    private final double[] positions; // xyz per vertex
    private final int[] indices;      // 3 per triangle, counter-clockwise seen from outside
    private final float[] uvs;        // 6 per triangle (u,v per corner), in 0..1 "sprite-local" space
    private final int[] surfaces;     // 1 per triangle, see SurfaceIds

    public TriMesh(double[] positions, int[] indices, float[] uvs, int[] surfaces) {
        if (positions.length % 3 != 0 || indices.length % 3 != 0) throw new IllegalArgumentException("bad array sizes");
        int tris = indices.length / 3;
        if (uvs.length != tris * 6 || surfaces.length != tris) throw new IllegalArgumentException("attribute size mismatch");
        int verts = positions.length / 3;
        for (int i : indices) if (i < 0 || i >= verts) throw new IllegalArgumentException("index out of range: " + i);
        this.positions = positions;
        this.indices = indices;
        this.uvs = uvs;
        this.surfaces = surfaces;
    }

    public static final TriMesh EMPTY = new TriMesh(new double[0], new int[0], new float[0], new int[0]);

    public int vertexCount() { return positions.length / 3; }
    public int triangleCount() { return indices.length / 3; }
    public boolean isEmpty() { return indices.length == 0; }

    public double x(int v) { return positions[v * 3]; }
    public double y(int v) { return positions[v * 3 + 1]; }
    public double z(int v) { return positions[v * 3 + 2]; }
    public Vector3 vertex(int v) { return new Vector3(positions[v * 3], positions[v * 3 + 1], positions[v * 3 + 2]); }

    /** Vertex index of corner {@code corner} (0..2) of triangle {@code tri}. */
    public int index(int tri, int corner) { return indices[tri * 3 + corner]; }
    public float u(int tri, int corner) { return uvs[tri * 6 + corner * 2]; }
    public float v(int tri, int corner) { return uvs[tri * 6 + corner * 2 + 1]; }
    public int surface(int tri) { return surfaces[tri]; }

    public Vector3 corner(int tri, int corner) { return vertex(index(tri, corner)); }

    /** Unnormalised face normal (length = 2 * area). */
    public Vector3 faceNormalScaled(int tri) {
        Vector3 a = corner(tri, 0), b = corner(tri, 1), c = corner(tri, 2);
        return b.sub(a).cross(c.sub(a));
    }

    public double[] positionsCopy() { return positions.clone(); }
    public int[] indicesCopy() { return indices.clone(); }
    public float[] uvsCopy() { return uvs.clone(); }
    public int[] surfacesCopy() { return surfaces.clone(); }

    public Vector3[] boundsMinMax() {
        if (vertexCount() == 0) return new Vector3[]{Vector3.ZERO, Vector3.ZERO};
        double minX = Double.POSITIVE_INFINITY, minY = minX, minZ = minX;
        double maxX = Double.NEGATIVE_INFINITY, maxY = maxX, maxZ = maxX;
        for (int i = 0; i < positions.length; i += 3) {
            minX = Math.min(minX, positions[i]); maxX = Math.max(maxX, positions[i]);
            minY = Math.min(minY, positions[i + 1]); maxY = Math.max(maxY, positions[i + 1]);
            minZ = Math.min(minZ, positions[i + 2]); maxZ = Math.max(maxZ, positions[i + 2]);
        }
        return new Vector3[]{new Vector3(minX, minY, minZ), new Vector3(maxX, maxY, maxZ)};
    }

    /** Returns a copy with every vertex translated by -offset (used to re-centre on the centre of mass). */
    public TriMesh translated(Vector3 delta) {
        double[] p = positions.clone();
        for (int i = 0; i < p.length; i += 3) {
            p[i] += delta.x();
            p[i + 1] += delta.y();
            p[i + 2] += delta.z();
        }
        return new TriMesh(p, indices, uvs, surfaces);
    }

    /** Copy containing only the given triangles, with unused vertices removed. */
    public TriMesh subset(int[] triangles) {
        int[] remap = new int[vertexCount()];
        Arrays.fill(remap, -1);
        int nextVertex = 0;
        int[] newIdx = new int[triangles.length * 3];
        float[] newUv = new float[triangles.length * 6];
        int[] newSurf = new int[triangles.length];
        for (int t = 0; t < triangles.length; t++) {
            int src = triangles[t];
            for (int c = 0; c < 3; c++) {
                int v = indices[src * 3 + c];
                if (remap[v] < 0) remap[v] = nextVertex++;
                newIdx[t * 3 + c] = remap[v];
            }
            System.arraycopy(uvs, src * 6, newUv, t * 6, 6);
            newSurf[t] = surfaces[src];
        }
        double[] newPos = new double[nextVertex * 3];
        for (int v = 0; v < remap.length; v++) {
            if (remap[v] >= 0) System.arraycopy(positions, v * 3, newPos, remap[v] * 3, 3);
        }
        return new TriMesh(newPos, newIdx, newUv, newSurf);
    }

    /** All triangles, with unused vertices removed. */
    public TriMesh compact() {
        int[] all = new int[triangleCount()];
        for (int i = 0; i < all.length; i++) all[i] = i;
        return subset(all);
    }
}
