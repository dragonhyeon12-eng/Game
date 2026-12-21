package dev.physicssaber.core.lighting;

/**
 * Coloured light falloff for the additive "light splash" drawn on block faces near a glowing cut.
 *
 * <p>Minecraft's lightmap has one block-light channel, so the light written by {@link LightField}
 * cannot be red. The splash adds the light's colour on top of the surfaces it reaches: quadratic
 * distance falloff to zero at {@code radius}, times Lambert's cosine between the surface normal and
 * the direction to the light.
 */
public final class ColoredSplash {
    public static final double MAX_RADIUS = 8;

    private ColoredSplash() {}

    /** Splash radius in blocks for a light of the given luminance (0..15). */
    public static double radius(double luminance) {
        return luminance <= 0 ? 0 : Math.min(MAX_RADIUS, 1 + luminance * 0.45);
    }

    /**
     * Intensity (0..1) at a surface point.
     *
     * @param tx,ty,tz vector from the surface point to the light
     * @param nx,ny,nz unit surface normal
     */
    public static double intensity(double tx, double ty, double tz, double nx, double ny, double nz, double radius) {
        if (radius <= 0) return 0;
        double d = Math.sqrt(tx * tx + ty * ty + tz * tz);
        if (d >= radius) return 0;
        double cos = d < 1e-6 ? 1 : (tx * nx + ty * ny + tz * nz) / d;
        if (cos <= 0) return 0;
        double f = 1 - d / radius;
        return f * f * cos;
    }
}
