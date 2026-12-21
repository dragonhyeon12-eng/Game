package dev.physicssaber.core.fx;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/**
 * Spikes of an impact-frame starburst, in the 2-D plane facing the viewer. One long pair lies along
 * the slash direction and a shorter pair crosses it. A few short, seeded-random spikes fill the gaps,
 * so the burst reads as sharp and clean rather than noisy. Pure and deterministic for a seed.
 */
public final class ImpactPattern {
    /** One spike: direction (radians), length and base half-width, both relative to the burst size. */
    public record Spike(double angle, double length, double halfWidth) {}

    public static final int SECONDARY_SPIKES = 6;

    private ImpactPattern() {}

    public static List<Spike> spikes(double mainAngle, long seed) {
        List<Spike> out = new ArrayList<>(4 + SECONDARY_SPIKES);
        out.add(new Spike(mainAngle, 1.7, 0.075));
        out.add(new Spike(mainAngle + Math.PI, 1.7, 0.075));
        out.add(new Spike(mainAngle + Math.PI / 2, 0.9, 0.055));
        out.add(new Spike(mainAngle - Math.PI / 2, 0.9, 0.055));
        Random rnd = new Random(seed);
        for (int i = 0; i < SECONDARY_SPIKES; i++) {
            // Spread evenly around the circle with jitter, avoiding the main axes.
            double angle = mainAngle + (i + 0.5) * (2 * Math.PI / SECONDARY_SPIKES) + (rnd.nextDouble() - 0.5) * 0.5;
            out.add(new Spike(angle, 0.3 + rnd.nextDouble() * 0.6, 0.03 + rnd.nextDouble() * 0.02));
        }
        return out;
    }
}
