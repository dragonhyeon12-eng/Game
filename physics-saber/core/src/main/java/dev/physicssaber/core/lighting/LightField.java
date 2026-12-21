package dev.physicssaber.core.lighting;

import java.util.Arrays;
import java.util.function.LongConsumer;

/**
 * An immutable set of point light sources that add block light to the world around them, in the
 * same 0..15 scale as Minecraft block light.
 *
 * <p>A source of luminance {@code L} at {@code p} lights the block whose centre is {@code c} with
 * {@code round(L - |c - p|)}, the same linear one-level-per-block falloff as vanilla block light but
 * measured in Euclidean distance and not blocked by walls (so it stays cheap enough to evaluate inside
 * chunk meshing). Overlapping sources take the maximum, as vanilla light does.
 *
 * <p>Instances are immutable, so a field can be published to chunk-meshing worker threads through a
 * single volatile reference without locking.
 */
public final class LightField {
    public static final LightField EMPTY = new LightField(new double[0], new float[0], 0);
    public static final int MAX_LEVEL = 15;

    private final double[] xyz;
    private final float[] luminance;
    private final int count;
    private final double minX, minY, minZ, maxX, maxY, maxZ;

    private LightField(double[] xyz, float[] luminance, int count) {
        this.xyz = xyz;
        this.luminance = luminance;
        this.count = count;
        double ax = Double.POSITIVE_INFINITY, ay = ax, az = ax, bx = Double.NEGATIVE_INFINITY, by = bx, bz = bx;
        for (int i = 0; i < count; i++) {
            double r = luminance[i];
            ax = Math.min(ax, xyz[3 * i] - r); bx = Math.max(bx, xyz[3 * i] + r);
            ay = Math.min(ay, xyz[3 * i + 1] - r); by = Math.max(by, xyz[3 * i + 1] + r);
            az = Math.min(az, xyz[3 * i + 2] - r); bz = Math.max(bz, xyz[3 * i + 2] + r);
        }
        minX = ax; minY = ay; minZ = az; maxX = bx; maxY = by; maxZ = bz;
    }

    public boolean isEmpty() {
        return count == 0;
    }

    public int size() {
        return count;
    }

    /** Dynamic block-light level (0..15) at the block with the given integer coordinates. */
    public int levelAt(int bx, int by, int bz) {
        if (count == 0) return 0;
        double cx = bx + 0.5, cy = by + 0.5, cz = bz + 0.5;
        if (cx < minX || cx > maxX || cy < minY || cy > maxY || cz < minZ || cz > maxZ) return 0;
        double best = 0;
        for (int i = 0; i < count; i++) {
            double l = luminance[i];
            if (l <= best) continue;
            double dx = cx - xyz[3 * i], dy = cy - xyz[3 * i + 1], dz = cz - xyz[3 * i + 2];
            double d2 = dx * dx + dy * dy + dz * dz;
            if (d2 >= l * l) continue;
            double v = l - Math.sqrt(d2);
            if (v > best) best = v;
        }
        return Math.min(MAX_LEVEL, (int) (best + 0.5));
    }

    /**
     * Luminance (0..15) of a glowing surface: proportional to its perceived {@code emission} (0..1),
     * reduced for small surfaces so a sliver does not light a room like a torch.
     *
     * @param area surface area in square blocks (square metres)
     */
    public static float luminance(double emission, double area, double intensity) {
        if (emission <= 0 || area <= 0 || intensity <= 0) return 0;
        double size = Math.min(1, 0.35 + 0.65 * Math.sqrt(area));
        return (float) Math.min(MAX_LEVEL, MAX_LEVEL * emission * size * intensity);
    }

    /** Light level as the integer a source would show at distance 0; 0 means "no light". */
    public static int quantize(float luminance) {
        return Math.min(MAX_LEVEL, (int) (luminance + 0.5f));
    }

    /**
     * Emits the packed keys ({@link #sectionKey}) of every 16-block section a source of the given
     * luminance at {@code (x,y,z)} can light, i.e. the sections whose meshes must be rebuilt when it
     * appears, moves, changes level or disappears.
     */
    public static void footprintSections(double x, double y, double z, double luminance, LongConsumer out) {
        if (luminance < 0.5) return;
        double r = luminance; // levels fall to zero at distance L
        int x0 = Math.floorDiv((int) Math.floor(x - r), 16), x1 = Math.floorDiv((int) Math.floor(x + r), 16);
        int y0 = Math.floorDiv((int) Math.floor(y - r), 16), y1 = Math.floorDiv((int) Math.floor(y + r), 16);
        int z0 = Math.floorDiv((int) Math.floor(z - r), 16), z1 = Math.floorDiv((int) Math.floor(z + r), 16);
        for (int sx = x0; sx <= x1; sx++)
            for (int sy = y0; sy <= y1; sy++)
                for (int sz = z0; sz <= z1; sz++)
                    out.accept(sectionKey(sx, sy, sz));
    }

    /** Packs section coordinates (x, z: 22 bits, y: 20 bits, signed). */
    public static long sectionKey(int sx, int sy, int sz) {
        return ((long) sx & 0x3FFFFFL) << 42 | ((long) sz & 0x3FFFFFL) << 20 | ((long) sy & 0xFFFFFL);
    }

    public static int sectionX(long key) { return (int) (key >> 42); }
    public static int sectionZ(long key) { return (int) (key << 22 >> 42); }
    public static int sectionY(long key) { return (int) (key << 44 >> 44); }

    public static Builder builder() {
        return new Builder();
    }

    public static final class Builder {
        private double[] xyz = new double[24];
        private float[] lum = new float[8];
        private int count;

        /** Adds a source; sources below half a level are ignored. */
        public Builder add(double x, double y, double z, float luminance) {
            if (!(luminance >= 0.5f)) return this;
            if (count == lum.length) {
                lum = Arrays.copyOf(lum, count * 2);
                xyz = Arrays.copyOf(xyz, count * 6);
            }
            xyz[3 * count] = x; xyz[3 * count + 1] = y; xyz[3 * count + 2] = z;
            lum[count++] = Math.min(MAX_LEVEL, luminance);
            return this;
        }

        public LightField build() {
            return count == 0 ? EMPTY : new LightField(Arrays.copyOf(xyz, 3 * count), Arrays.copyOf(lum, count), count);
        }
    }
}
