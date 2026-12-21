package dev.physicssaber.core.lab;

import dev.physicssaber.core.collision.VoxelSetWorld;
import dev.physicssaber.core.fragment.Cutter;
import dev.physicssaber.core.fragment.FragmentShape;
import dev.physicssaber.core.geometry.MeshValidation;
import dev.physicssaber.core.geometry.ObjWriter;
import dev.physicssaber.core.geometry.Plane;
import dev.physicssaber.core.geometry.SurfaceIds;
import dev.physicssaber.core.geometry.TestShapes;
import dev.physicssaber.core.geometry.TriMesh;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.core.physics.PhysicsSettings;
import dev.physicssaber.core.physics.PhysicsWorld;
import dev.physicssaber.core.physics.RigidBody;

import javax.imageio.ImageIO;
import java.awt.Color;
import java.awt.Font;
import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.image.BufferedImage;
import java.io.File;
import java.io.FileWriter;
import java.io.IOException;
import java.io.Writer;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

/**
 * Standalone geometry laboratory. Runs without Minecraft:
 * <pre>
 *   ./gradlew :core:runLab                       (default scenarios)
 *   ./gradlew :core:runLab --args="--plane 1,0.4,0.2,0 --plane 0,1,0,0.1"
 * </pre>
 * A plane is given as {@code nx,ny,nz,offset} relative to the shape's centre (offset along the
 * normal). Writes OBJ files of every piece and a PNG contact sheet of the simulation into
 * {@code lab-output/}.
 */
public final class GeometryLab {
    private record Frag(FragmentShape shape, RigidBody body) {}

    public static void main(String[] args) throws IOException {
        Locale.setDefault(Locale.ROOT);
        System.setProperty("java.awt.headless", "true");
        List<double[]> planes = new ArrayList<>();
        for (int i = 0; i < args.length; i++) {
            if (args[i].equals("--plane") && i + 1 < args.length) {
                String[] p = args[++i].split(",");
                planes.add(new double[]{Double.parseDouble(p[0]), Double.parseDouble(p[1]), Double.parseDouble(p[2]),
                        p.length > 3 ? Double.parseDouble(p[3]) : 0});
            }
        }
        if (planes.isEmpty()) {
            planes.add(new double[]{1, 0.35, 0.2, 0.05});
            planes.add(new double[]{0.2, 1, -0.45, -0.1});
        }
        File out = new File(".").getAbsoluteFile();
        runScenario("cube", TestShapes.cube(1), new Vector3(0, 1.2, 0), planes, out);
        List<double[]> uPlanes = new ArrayList<>();
        uPlanes.add(new double[]{0.08, 1, 0.05, 0.0});
        runScenario("ushape", TestShapes.uShape(0.5).translated(new Vector3(-0.75, -0.75, -0.25)), new Vector3(0, 1.0, 0), uPlanes, out);
    }

    private static void runScenario(String name, TriMesh mesh, Vector3 start, List<double[]> planes, File outDir) throws IOException {
        System.out.println("=== Scenario '" + name + "' ===");
        VoxelSetWorld world = new VoxelSetWorld().fill(-8, -1, -8, 8, -1, 8);
        PhysicsWorld physics = new PhysicsWorld(new PhysicsSettings(), world);
        Vector3[] centroid = new Vector3[1];
        FragmentShape original = FragmentShape.fromMesh(mesh, centroid);
        Quaternion rot0 = Quaternion.fromAxisAngle(Vector3.UNIT_Y, 0.35);
        List<Frag> frags = new ArrayList<>();
        frags.add(new Frag(original, original.createBody(2000, start, rot0)));
        System.out.printf("input: %d triangles, volume %.4f, closed=%b%n", mesh.triangleCount(), original.volume(),
                MeshValidation.isClosedManifold(mesh));

        // Apply each configured cut (at t = 0, all through the shape's centre plus offset).
        int serial = 0;
        for (double[] p : planes) {
            Vector3 n = new Vector3(p[0], p[1], p[2]).normalize();
            Plane plane = Plane.throughPoint(n, start.addScaled(n, p[3]));
            List<Frag> next = new ArrayList<>();
            for (Frag f : frags) {
                long t0 = System.nanoTime();
                List<Cutter.Piece> pieces = Cutter.cut(f.shape, f.body.position, f.body.orientation, f.body.velocity,
                        f.body.angularVelocity, plane, SurfaceIds.cut(serial), 1e-4);
                double ms = (System.nanoTime() - t0) / 1e6;
                if (pieces.isEmpty()) {
                    next.add(f);
                    continue;
                }
                System.out.printf("cut %d: %d tris -> %d pieces in %.2f ms%n", serial, f.shape.localMesh().triangleCount(), pieces.size(), ms);
                for (Cutter.Piece piece : pieces) {
                    RigidBody b = piece.shape().createBody(2000, piece.position(), piece.orientation());
                    // Small separation impulse away from the cut plane so the pieces part visibly.
                    b.velocity = piece.velocity().addScaled(plane.normal(), 0.6 * piece.side());
                    next.add(new Frag(piece.shape(), b));
                }
            }
            frags = next;
            serial++;
        }
        double totalVolume = 0;
        boolean allClosed = true;
        for (Frag f : frags) {
            totalVolume += f.shape.volume();
            allClosed &= MeshValidation.isClosedManifold(f.shape.localMesh());
            physics.addBody(f.body);
        }
        System.out.printf("pieces: %d, total volume %.6f (input %.6f), all watertight=%b%n",
                frags.size(), totalVolume, original.volume(), allClosed);

        // Write OBJ at t = 0.
        writeObj(new File(outDir, name + "_pieces.obj"), frags);

        // Simulate and render frames.
        double[] times = {0.0, 0.5, 1.5, 3.0, 5.0, 8.0};
        int w = 480, h = 360;
        BufferedImage sheet = new BufferedImage(w * 3, h * 2, BufferedImage.TYPE_INT_RGB);
        Graphics2D g = sheet.createGraphics();
        g.setRenderingHint(RenderingHints.KEY_TEXT_ANTIALIASING, RenderingHints.VALUE_TEXT_ANTIALIAS_ON);
        double t = 0;
        int frame = 0;
        final int cutsDone = serial;
        while (frame < times.length) {
            if (t >= times[frame] - 1e-9) {
                final double now = t;
                SoftwareRenderer r = new SoftwareRenderer(w, h, new Vector3(2.6, 2.5, 3.4), new Vector3(0, 0.55, 0), 50);
                r.floor(5);
                for (Frag f : frags) {
                    r.mesh(f.shape.localMesh(), f.body.position, f.body.orientation, s -> now, new double[]{0.62, 0.62, 0.64});
                }
                g.drawImage(r.image(), (frame % 3) * w, (frame / 3) * h, null);
                g.setColor(Color.WHITE);
                g.setFont(new Font(Font.SANS_SERIF, Font.BOLD, 16));
                int awake = 0;
                for (Frag f : frags) if (!f.body.isSleeping()) awake++;
                g.drawString(String.format("%s  t = %.1f s   pieces %d   awake %d", name, t, frags.size(), awake),
                        (frame % 3) * w + 10, (frame / 3) * h + 22);
                frame++;
                continue;
            }
            physics.step(0.05);
            t += 0.05;
        }
        g.dispose();
        File png = new File(outDir, name + "_sheet.png");
        ImageIO.write(sheet, "png", png);
        for (Frag f : frags) {
            System.out.printf("  piece vol=%.4f  final pos=(%.3f, %.3f, %.3f) sleeping=%b%n", f.shape.volume(),
                    f.body.position.x(), f.body.position.y(), f.body.position.z(), f.body.isSleeping());
        }
        System.out.println("wrote " + png.getPath() + " and " + name + "_pieces.obj (" + cutsDone + " cuts)");
    }

    private static void writeObj(File file, List<Frag> frags) throws IOException {
        List<TriMesh> meshes = new ArrayList<>();
        List<Vector3> offsets = new ArrayList<>();
        for (Frag f : frags) {
            // Bake orientation into the exported mesh.
            TriMesh m = f.shape.localMesh();
            double[] pos = m.positionsCopy();
            for (int i = 0; i < pos.length; i += 3) {
                Vector3 v = f.body.orientation.rotate(new Vector3(pos[i], pos[i + 1], pos[i + 2]));
                pos[i] = v.x(); pos[i + 1] = v.y(); pos[i + 2] = v.z();
            }
            meshes.add(new TriMesh(pos, m.indicesCopy(), m.uvsCopy(), m.surfacesCopy()));
            offsets.add(f.body.position);
        }
        try (Writer w = new FileWriter(file)) {
            ObjWriter.write(w, meshes, offsets);
        }
    }
}
