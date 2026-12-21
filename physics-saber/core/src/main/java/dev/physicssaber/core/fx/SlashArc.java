package dev.physicssaber.core.fx;

/**
 * Shape of a slash trail: a tapered crescent lying in the cut plane.
 *
 * <p>In plane coordinates, {@code a} runs along the sweep direction and {@code b} across it. The
 * centreline is the parabola {@code b(u) = sag * (1 - u^2) - sag / 2} for {@code u} in [-1, 1], scaled
 * so {@code a} spans [-halfLength, halfLength]. It therefore bows through the centre of the cut, and
 * its width tapers to sharp points at both ends. All methods are pure.
 */
public record SlashArc(double halfLength, double sag, double maxWidth) {

    /** Arc proportioned for a cut cross-section of the given radius (blocks). */
    public static SlashArc forCut(double crossSectionRadius) {
        double half = 1.35 * crossSectionRadius + 0.5;
        return new SlashArc(half, 0.22 * half, 0.2 * half);
    }

    /** Position along the sweep direction at parameter u (-1..1). */
    public double a(double u) {
        return u * halfLength;
    }

    /** Offset across the sweep at parameter u. */
    public double b(double u) {
        return sag * (1 - u * u) - sag * 0.5;
    }

    /** Derivative of {@link #b} with respect to {@link #a}. */
    public double slope(double u) {
        return (-2 * sag * u) / halfLength;
    }

    /** Full width at parameter u: widest in the middle, zero at the tips. */
    public double width(double u) {
        double t = 1 - u * u;
        return t <= 0 ? 0 : maxWidth * Math.pow(t, 0.6);
    }
}
