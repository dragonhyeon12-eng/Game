package dev.physicssaber.core.geometry;

import dev.physicssaber.core.math.Vector3;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Area, area-weighted centroid, mean outward normal and radius (largest distance of a vertex from the
 * centroid), in mesh-local coordinates, of each cut surface of a mesh, grouped by cut serial. Used to place and size the light emitted by a hot cut.
 */
public record CutSurfaceStats(int serial, double area, Vector3 centroid, Vector3 normal, double radius) {

    public static List<CutSurfaceStats> of(TriMesh mesh) {
        Map<Integer, double[]> acc = new LinkedHashMap<>(); // serial -> {area, sx, sy, sz, nx, ny, nz}
        for (int t = 0; t < mesh.triangleCount(); t++) {
            int s = mesh.surface(t);
            if (!SurfaceIds.isCut(s)) continue;
            Vector3 n2 = mesh.faceNormalScaled(t); // = 2 * area * unit normal
            double a = 0.5 * n2.length();
            if (a <= 0) continue;
            Vector3 c = mesh.corner(t, 0).add(mesh.corner(t, 1)).add(mesh.corner(t, 2)).scale(1.0 / 3);
            double[] v = acc.computeIfAbsent(SurfaceIds.cutSerial(s), k -> new double[7]);
            v[0] += a; v[1] += c.x() * a; v[2] += c.y() * a; v[3] += c.z() * a;
            v[4] += n2.x(); v[5] += n2.y(); v[6] += n2.z();
        }
        List<CutSurfaceStats> out = new ArrayList<>(acc.size());
        acc.forEach((serial, v) -> {
            Vector3 c = new Vector3(v[1] / v[0], v[2] / v[0], v[3] / v[0]);
            double r = 0;
            for (int t = 0; t < mesh.triangleCount(); t++) {
                int s = mesh.surface(t);
                if (!SurfaceIds.isCut(s) || SurfaceIds.cutSerial(s) != serial) continue;
                for (int k = 0; k < 3; k++) r = Math.max(r, mesh.corner(t, k).distance(c));
            }
            out.add(new CutSurfaceStats(serial, v[0], c, new Vector3(v[4], v[5], v[6]).normalize(), r));
        });
        return out;
    }
}
