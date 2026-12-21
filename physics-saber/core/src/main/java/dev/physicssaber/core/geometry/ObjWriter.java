package dev.physicssaber.core.geometry;

import dev.physicssaber.core.math.Vector3;

import java.io.IOException;
import java.io.Writer;
import java.util.List;

/** Wavefront OBJ export for inspecting lab output in any 3D viewer. */
public final class ObjWriter {
    private ObjWriter() {}

    public static void write(Writer w, List<TriMesh> pieces, List<Vector3> offsets) throws IOException {
        int base = 1;
        for (int p = 0; p < pieces.size(); p++) {
            TriMesh m = pieces.get(p);
            Vector3 off = offsets.get(p);
            w.write("o piece_" + p + "\n");
            for (int v = 0; v < m.vertexCount(); v++) {
                w.write(String.format(java.util.Locale.ROOT, "v %.6f %.6f %.6f%n", m.x(v) + off.x(), m.y(v) + off.y(), m.z(v) + off.z()));
            }
            String group = null;
            for (int t = 0; t < m.triangleCount(); t++) {
                String g = SurfaceIds.isCut(m.surface(t)) ? "cut" : "original";
                if (!g.equals(group)) {
                    w.write("g piece_" + p + "_" + g + "\n");
                    group = g;
                }
                w.write("f " + (m.index(t, 0) + base) + " " + (m.index(t, 1) + base) + " " + (m.index(t, 2) + base) + "\n");
            }
            base += m.vertexCount();
        }
    }
}
