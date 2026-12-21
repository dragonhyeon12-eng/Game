package dev.physicssaber.core.geometry;

import dev.physicssaber.core.math.Vector3;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Area and area-weighted centroid (in mesh-local coordinates) of each cut surface of a mesh, grouped
 * by cut serial. Used to place and size the light emitted by a hot cut.
 */
public record CutSurfaceStats(int serial, double area, Vector3 centroid) {

    public static List<CutSurfaceStats> of(TriMesh mesh) {
        Map<Integer, double[]> acc = new LinkedHashMap<>(); // serial -> {area, sx, sy, sz}
        for (int t = 0; t < mesh.triangleCount(); t++) {
            int s = mesh.surface(t);
            if (!SurfaceIds.isCut(s)) continue;
            double a = 0.5 * mesh.faceNormalScaled(t).length();
            if (a <= 0) continue;
            Vector3 c = mesh.corner(t, 0).add(mesh.corner(t, 1)).add(mesh.corner(t, 2)).scale(1.0 / 3);
            double[] v = acc.computeIfAbsent(SurfaceIds.cutSerial(s), k -> new double[4]);
            v[0] += a; v[1] += c.x() * a; v[2] += c.y() * a; v[3] += c.z() * a;
        }
        List<CutSurfaceStats> out = new ArrayList<>(acc.size());
        acc.forEach((serial, v) -> out.add(new CutSurfaceStats(serial, v[0], new Vector3(v[1] / v[0], v[2] / v[0], v[3] / v[0]))));
        return out;
    }
}
