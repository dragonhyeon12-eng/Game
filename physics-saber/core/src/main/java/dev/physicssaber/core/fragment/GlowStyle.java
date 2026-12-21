package dev.physicssaber.core.fragment;

/**
 * How a hot cut looks while it cools. Purely visual; the heat itself ({@link ThermalModel}) is
 * server-authoritative and shared by every style.
 */
public enum GlowStyle {
    /**
     * Overdriven neon red with a white-hot centre. For most of the cooling time it stays at full
     * brightness: the cut face burns white inside a red glow, then turns neon red, then collapses through
     * dim crimson to charred black.
     */
    NEON {
        @Override
        public double emission(double heat) {
            double x = clamp01(heat / NEON_FULL_UNTIL);
            return x * x * (3 - 2 * x); // smoothstep: full brightness above NEON_FULL_UNTIL
        }

        @Override
        public float[] hue(double heat) {
            // Overexposure: near the top of the range the red channel is clipped and the others bleed in,
            // the way an over-bright neon tube or red laser reads as pink-white at its core.
            double core = clamp01((heat - NEON_CORE_FROM) / (1 - NEON_CORE_FROM));
            core *= core;
            return new float[]{1f,
                    (float) (NEON_RED[1] + (NEON_CORE[1] - NEON_RED[1]) * core),
                    (float) (NEON_RED[2] + (NEON_CORE[2] - NEON_RED[2]) * core)};
        }

        @Override
        public double whiteness(double heat) {
            double x = clamp01((heat - NEON_WHITE_UNTIL) / (NEON_WHITE_FROM - NEON_WHITE_UNTIL));
            return x * x * (3 - 2 * x);
        }
    },
    /** Physically based incandescence (see {@link Incandescence}): yellow-orange, deep red, char. */
    BLACKBODY {
        @Override
        public double emission(double heat) {
            return Incandescence.emission(heat);
        }

        @Override
        public float[] hue(double heat) {
            return Incandescence.hue(heat);
        }
    };

    /** Saturated neon red (sRGB). */
    static final double[] NEON_RED = {1.0, 0.03, 0.06};
    /** Blown-out core colour at maximum heat. */
    static final double[] NEON_CORE = {1.0, 0.16, 0.18};
    /** Neon stays at full brightness while heat is above this. */
    static final double NEON_FULL_UNTIL = 0.35;
    /** The cut's centre is fully white above this heat (~3.4 s of the default 6.5 s)... */
    static final double NEON_WHITE_FROM = 0.45;
    /** ...and has turned fully neon red below this one. */
    static final double NEON_WHITE_UNTIL = 0.2;
    /** The hot-pink tint of the glow appears above this heat. */
    static final double NEON_CORE_FROM = 0.75;

    /** Perceived brightness 0..1; 0 means the cut no longer glows. */
    public abstract double emission(double heat);

    /** Colour of the glow (sRGB), brightest channel 1. */
    public abstract float[] hue(double heat);

    /**
     * How white-hot the centre of the cut is (0..1). The cut face itself is drawn from {@link #core},
     * which blends {@link #hue} toward white by this amount, while the halo and the light cast on the
     * world keep the style's colour, like a lightsaber blade: white core, coloured glow.
     */
    public double whiteness(double heat) {
        return 0;
    }

    /** Colour of the glowing cut face itself: the hue blended toward white by {@link #whiteness}, times emission. */
    public float[] core(double heat) {
        float[] c = hue(heat);
        float w = (float) whiteness(heat);
        float e = (float) emission(heat);
        for (int i = 0; i < 3; i++) c[i] = (c[i] + (1 - c[i]) * w) * e;
        return c;
    }

    /** Displayed glow colour: {@link #hue} scaled by {@link #emission}. */
    public float[] glow(double heat) {
        float[] c = hue(heat);
        float e = (float) emission(heat);
        c[0] *= e; c[1] *= e; c[2] *= e;
        return c;
    }

    private static double clamp01(double v) {
        return v < 0 ? 0 : (v > 1 ? 1 : v);
    }
}
