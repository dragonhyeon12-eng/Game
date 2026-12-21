package dev.physicssaber.core.fragment;

/**
 * Heat of a freshly cut surface as a function of its age. 1 = glowing red-hot, 0 = cold/black.
 * Uses a smooth ease-out so the glow lingers briefly then fades; fully cold after {@code coolSeconds}.
 */
public final class ThermalModel {
    public static final double DEFAULT_COOL_SECONDS = 6.5;

    private ThermalModel() {}

    public static double heat(double ageSeconds, double coolSeconds) {
        if (ageSeconds <= 0) return 1;
        if (ageSeconds >= coolSeconds) return 0;
        double t = ageSeconds / coolSeconds;
        double inv = 1 - t;
        return inv * inv * (1 + 2 * t); // smoothstep-shaped 1 -> 0 with zero slope at both ends
    }

    /** Glow colour (RGB 0..1) for a given heat: bright red-orange when fresh, deep red, then black. */
    public static float[] glowColor(double heat) {
        double h = Math.max(0, Math.min(1, heat));
        float r = (float) Math.min(1, h * 1.8);
        float g = (float) Math.max(0, (h - 0.5) * 0.7);
        float b = (float) Math.max(0, (h - 0.8) * 0.4);
        return new float[]{r, g, b};
    }
}
