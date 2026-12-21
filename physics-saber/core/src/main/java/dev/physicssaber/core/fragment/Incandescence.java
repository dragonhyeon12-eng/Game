package dev.physicssaber.core.fragment;

/**
 * Physically based glow of a hot cut surface.
 *
 * <p>Heat (0..1, from {@link ThermalModel}) maps linearly to a surface temperature between
 * {@link #COLD_KELVIN} and {@link #HOT_KELVIN}. The emitted colour is the chromaticity of a black body at
 * that temperature: Planck's law integrated against the CIE 1931 colour-matching functions (analytic
 * multi-lobe fit of Wyman, Sloan &amp; Shirley 2013), converted to sRGB. A cooling cut therefore goes
 * yellow-orange, orange, deep red, then stops glowing near the Draper point (~800 K), rather than
 * just fading a fixed red.
 *
 * <p>Visible radiance spans about six orders of magnitude over that range, so {@link #emission(double)}
 * is a log-compressed brightness (roughly what an eye adapting to the scene perceives), 0 at or below
 * about 800 K and 1 at the hottest. Results are tabulated once at class load; lookups are cheap.
 */
public final class Incandescence {
    public static final double HOT_KELVIN = 1750;
    public static final double COLD_KELVIN = 750;
    /** Decades of luminance mapped onto the 0..1 emission range. */
    private static final double DECADES = 6.0;

    private static final int LUT_SIZE = 256;
    private static final float[] LUT_R = new float[LUT_SIZE + 1];
    private static final float[] LUT_G = new float[LUT_SIZE + 1];
    private static final float[] LUT_B = new float[LUT_SIZE + 1];
    private static final float[] LUT_E = new float[LUT_SIZE + 1];

    static {
        double hotY = blackBodyXyz(HOT_KELVIN)[1];
        for (int i = 0; i <= LUT_SIZE; i++) {
            double heat = (double) i / LUT_SIZE;
            double t = temperatureKelvin(heat);
            double[] xyz = blackBodyXyz(t);
            double r = 3.2406 * xyz[0] - 1.5372 * xyz[1] - 0.4986 * xyz[2];
            double g = -0.9689 * xyz[0] + 1.8758 * xyz[1] + 0.0415 * xyz[2];
            double b = 0.0557 * xyz[0] - 0.2040 * xyz[1] + 1.0570 * xyz[2];
            r = Math.max(r, 0); g = Math.max(g, 0); b = Math.max(b, 0);
            double m = Math.max(r, Math.max(g, b));
            if (m <= 0) { r = 1; g = 0; b = 0; m = 1; }
            LUT_R[i] = (float) srgbEncode(r / m);
            LUT_G[i] = (float) srgbEncode(g / m);
            LUT_B[i] = (float) srgbEncode(b / m);
            double rel = xyz[1] / hotY;
            LUT_E[i] = (float) clamp01(1 + Math.log10(Math.max(rel, 1e-30)) / DECADES);
        }
        LUT_E[0] = 0;
    }

    private Incandescence() {}

    public static double temperatureKelvin(double heat) {
        return COLD_KELVIN + clamp01(heat) * (HOT_KELVIN - COLD_KELVIN);
    }

    /** Perceived glow brightness, 0..1: zero once cooled below visible incandescence. */
    public static double emission(double heat) {
        return lerpLut(LUT_E, heat);
    }

    /** Hue of the glow as sRGB (gamma-encoded), normalised so the brightest channel is 1. */
    public static float[] hue(double heat) {
        return new float[]{(float) lerpLut(LUT_R, heat), (float) lerpLut(LUT_G, heat), (float) lerpLut(LUT_B, heat)};
    }

    /** Displayed glow colour: {@link #hue} scaled by {@link #emission}. Black when cold. */
    public static float[] glow(double heat) {
        float[] c = hue(heat);
        float e = (float) emission(heat);
        c[0] *= e; c[1] *= e; c[2] *= e;
        return c;
    }

    private static double lerpLut(float[] lut, double heat) {
        double f = clamp01(heat) * LUT_SIZE;
        int i = Math.min((int) f, LUT_SIZE - 1);
        double t = f - i;
        return lut[i] + (lut[i + 1] - lut[i]) * t;
    }

    /** CIE XYZ (arbitrary scale, consistent across temperatures) of a black body, 380..780 nm. */
    static double[] blackBodyXyz(double kelvin) {
        double x = 0, y = 0, z = 0;
        for (int nm = 380; nm <= 780; nm += 2) {
            double l = nm;
            double radiance = 1.0 / (Math.pow(l * 1e-3, 5) * Math.expm1(1.4388e7 / (l * kelvin)));
            x += radiance * (1.056 * lobe(l, 599.8, 37.9, 31.0) + 0.362 * lobe(l, 442.0, 16.0, 26.7) - 0.065 * lobe(l, 501.1, 20.4, 26.2));
            y += radiance * (0.821 * lobe(l, 568.8, 46.9, 40.5) + 0.286 * lobe(l, 530.9, 16.3, 31.1));
            z += radiance * (1.217 * lobe(l, 437.0, 11.8, 36.0) + 0.681 * lobe(l, 459.0, 26.0, 13.8));
        }
        return new double[]{x, y, z};
    }

    private static double lobe(double l, double mu, double sLow, double sHigh) {
        double s = (l < mu ? sLow : sHigh);
        double d = (l - mu) / s;
        return Math.exp(-0.5 * d * d);
    }

    private static double srgbEncode(double linear) {
        return linear <= 0.0031308 ? 12.92 * linear : 1.055 * Math.pow(linear, 1 / 2.4) - 0.055;
    }

    private static double clamp01(double v) {
        return v < 0 ? 0 : (v > 1 ? 1 : v);
    }
}
