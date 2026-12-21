package dev.physicssaber.core.lab;

import dev.physicssaber.core.fragment.ThermalModel;
import dev.physicssaber.core.geometry.SurfaceIds;
import dev.physicssaber.core.geometry.TriMesh;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;

import java.awt.image.BufferedImage;
import java.util.Arrays;
import java.util.function.IntToDoubleFunction;

/** Minimal z-buffered triangle rasteriser for lab previews (no Minecraft, no GPU). */
final class SoftwareRenderer {
    private final int width, height;
    private final BufferedImage image;
    private final double[] depth;
    private final Vector3 eye, forward, right, up;
    private final double focal;
    private static final Vector3 LIGHT = new Vector3(0.4, 1.0, 0.25).normalize();

    SoftwareRenderer(int width, int height, Vector3 eye, Vector3 target, double fovDegrees) {
        this.width = width;
        this.height = height;
        this.image = new BufferedImage(width, height, BufferedImage.TYPE_INT_RGB);
        this.depth = new double[width * height];
        Arrays.fill(depth, Double.POSITIVE_INFINITY);
        this.eye = eye;
        this.forward = target.sub(eye).normalize();
        this.right = forward.cross(Vector3.UNIT_Y).normalize();
        this.up = right.cross(forward);
        this.focal = (height / 2.0) / Math.tan(Math.toRadians(fovDegrees) / 2);
        for (int y = 0; y < height; y++) {
            double t = (double) y / height;
            int c = rgb(0.55 - 0.25 * t, 0.68 - 0.25 * t, 0.85 - 0.2 * t);
            for (int x = 0; x < width; x++) image.setRGB(x, y, c);
        }
    }

    BufferedImage image() { return image; }

    void floor(int extent) {
        for (int x = -extent; x < extent; x++) {
            for (int z = -extent; z < extent; z++) {
                double shade = ((x + z) & 1) == 0 ? 0.36 : 0.30;
                Vector3 a = new Vector3(x, 0, z), b = new Vector3(x, 0, z + 1), c = new Vector3(x + 1, 0, z + 1), d = new Vector3(x + 1, 0, z);
                double[] col = {shade * 0.9, shade, shade * 0.8};
                triangle(a, b, c, col);
                triangle(a, c, d, col);
            }
        }
    }

    /** Draws a fragment mesh; {@code cutAge} maps a cut serial to the age of that cut in seconds. */
    void mesh(TriMesh mesh, Vector3 position, Quaternion orientation, IntToDoubleFunction cutAge, double[] baseColor) {
        for (int t = 0; t < mesh.triangleCount(); t++) {
            Vector3 a = orientation.rotate(mesh.corner(t, 0)).add(position);
            Vector3 b = orientation.rotate(mesh.corner(t, 1)).add(position);
            Vector3 c = orientation.rotate(mesh.corner(t, 2)).add(position);
            Vector3 n = b.sub(a).cross(c.sub(a)).normalize();
            double lambert = 0.45 + 0.55 * Math.max(0, n.dot(LIGHT));
            int surface = mesh.surface(t);
            double[] col;
            if (SurfaceIds.isCut(surface)) {
                double heat = ThermalModel.heat(cutAge.applyAsDouble(SurfaceIds.cutSerial(surface)), ThermalModel.DEFAULT_COOL_SECONDS);
                float[] glow = ThermalModel.glowColor(heat);
                double[] charred = {0.09 * lambert, 0.085 * lambert, 0.08 * lambert};
                col = new double[]{charred[0] + (glow[0] - charred[0]) * Math.min(1, heat * 1.6),
                        charred[1] + (glow[1] - charred[1]) * Math.min(1, heat * 1.6),
                        charred[2] + (glow[2] - charred[2]) * Math.min(1, heat * 1.6)};
            } else {
                // Faint per-face variation so the original faces read as distinct block faces.
                double f = 0.92 + 0.08 * ((surface * 37) % 5) / 4.0;
                col = new double[]{baseColor[0] * lambert * f, baseColor[1] * lambert * f, baseColor[2] * lambert * f};
            }
            triangle(a, b, c, col);
        }
    }

    private double[] project(Vector3 p) {
        Vector3 d = p.sub(eye);
        double z = d.dot(forward);
        if (z < 0.05) return null;
        return new double[]{width / 2.0 + d.dot(right) * focal / z, height / 2.0 - d.dot(up) * focal / z, z};
    }

    private void triangle(Vector3 a, Vector3 b, Vector3 c, double[] color) {
        // Back-face cull (meshes are closed and counter-clockwise from outside).
        if (b.sub(a).cross(c.sub(a)).dot(a.sub(eye)) >= 0) return;
        double[] pa = project(a), pb = project(b), pc = project(c);
        if (pa == null || pb == null || pc == null) return;
        int minX = (int) Math.max(0, Math.floor(Math.min(pa[0], Math.min(pb[0], pc[0]))));
        int maxX = (int) Math.min(width - 1, Math.ceil(Math.max(pa[0], Math.max(pb[0], pc[0]))));
        int minY = (int) Math.max(0, Math.floor(Math.min(pa[1], Math.min(pb[1], pc[1]))));
        int maxY = (int) Math.min(height - 1, Math.ceil(Math.max(pa[1], Math.max(pb[1], pc[1]))));
        double area = edge(pa, pb, pc[0], pc[1]);
        if (Math.abs(area) < 1e-12) return;
        int rgb = rgb(color[0], color[1], color[2]);
        for (int y = minY; y <= maxY; y++) {
            for (int x = minX; x <= maxX; x++) {
                double px = x + 0.5, py = y + 0.5;
                double w0 = edge(pb, pc, px, py) / area, w1 = edge(pc, pa, px, py) / area, w2 = edge(pa, pb, px, py) / area;
                if (w0 < 0 || w1 < 0 || w2 < 0) continue;
                double invZ = w0 / pa[2] + w1 / pb[2] + w2 / pc[2];
                double z = 1 / invZ;
                int i = y * width + x;
                if (z < depth[i]) {
                    depth[i] = z;
                    image.setRGB(x, y, rgb);
                }
            }
        }
    }

    private static double edge(double[] a, double[] b, double px, double py) {
        return (b[0] - a[0]) * (py - a[1]) - (b[1] - a[1]) * (px - a[0]);
    }

    private static int rgb(double r, double g, double b) {
        int ri = (int) Math.round(Math.max(0, Math.min(1, r)) * 255);
        int gi = (int) Math.round(Math.max(0, Math.min(1, g)) * 255);
        int bi = (int) Math.round(Math.max(0, Math.min(1, b)) * 255);
        return (ri << 16) | (gi << 8) | bi;
    }
}
