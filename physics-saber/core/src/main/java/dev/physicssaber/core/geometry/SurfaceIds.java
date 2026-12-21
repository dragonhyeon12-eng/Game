package dev.physicssaber.core.geometry;

/**
 * Per-triangle surface identifiers, packed into one int:
 * <pre>
 *   bit  30      cut flag: the triangle lies on a surface exposed by a cut
 *   bits 15..29  cut serial (cut surfaces only), which the thermal layer maps to the cut's time
 *   bits  3..14  material: an index into the fragment's material palette
 *   bits  0..2   face: block face direction 0..5 for original surfaces, {@link #CUT_FACE} for cuts
 * </pre>
 * Directions use Minecraft's {@code Direction} ordinal order (DOWN, UP, NORTH, SOUTH, WEST, EAST).
 * Original faces of material 0 are just the direction (0..5), as in the single-material prototype.
 */
public final class SurfaceIds {
    public static final int DOWN = 0, UP = 1, NORTH = 2, SOUTH = 3, WEST = 4, EAST = 5;
    /** Face value of cut surfaces. */
    public static final int CUT_FACE = 6;
    public static final int CUT_FLAG = 1 << 30;
    public static final int MAX_SERIAL = (1 << 15) - 1;
    public static final int MAX_MATERIAL = (1 << 12) - 1;
    private static final int MATERIAL_SHIFT = 3, SERIAL_SHIFT = 15;

    private SurfaceIds() {}

    /** An original block face of the given direction and palette material. */
    public static int face(int direction, int material) {
        if (direction < 0 || direction > 5) throw new IllegalArgumentException("direction " + direction);
        return (checkMaterial(material) << MATERIAL_SHIFT) | direction;
    }

    public static boolean isCut(int surface) { return (surface & CUT_FLAG) != 0; }

    /** A cut surface of palette material 0. */
    public static int cut(int serial) { return cut(serial, 0); }

    /** A cut surface through palette material {@code material}. */
    public static int cut(int serial, int material) {
        if (serial < 0 || serial > MAX_SERIAL) throw new IllegalArgumentException("serial " + serial);
        return CUT_FLAG | (serial << SERIAL_SHIFT) | (checkMaterial(material) << MATERIAL_SHIFT) | CUT_FACE;
    }

    public static int cutSerial(int surface) { return (surface >>> SERIAL_SHIFT) & MAX_SERIAL; }

    public static int material(int surface) { return (surface >>> MATERIAL_SHIFT) & MAX_MATERIAL; }

    /** Direction 0..5 of an original face, or {@link #CUT_FACE}. */
    public static int face(int surface) { return surface & 7; }

    /** The same surface with another palette material (used when palettes are merged or remapped). */
    public static int withMaterial(int surface, int material) {
        return (surface & ~(MAX_MATERIAL << MATERIAL_SHIFT)) | (checkMaterial(material) << MATERIAL_SHIFT);
    }

    /** The serial that follows {@code serial}, wrapping inside the encodable range. */
    public static int nextSerial(int serial) { return (serial + 1) & MAX_SERIAL; }

    private static int checkMaterial(int material) {
        if (material < 0 || material > MAX_MATERIAL) throw new IllegalArgumentException("material " + material);
        return material;
    }
}
