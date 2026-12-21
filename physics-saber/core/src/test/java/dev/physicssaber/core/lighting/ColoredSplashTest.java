package dev.physicssaber.core.lighting;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class ColoredSplashTest {
    @Test
    void radiusGrowsWithLuminanceAndIsCapped() {
        assertEquals(0, ColoredSplash.radius(0));
        assertTrue(ColoredSplash.radius(4) < ColoredSplash.radius(10));
        assertEquals(ColoredSplash.MAX_RADIUS, ColoredSplash.radius(100));
    }

    @Test
    void fallsOffWithDistanceAndAngle() {
        double r = 6;
        double above = ColoredSplash.intensity(0, 1, 0, 0, 1, 0, r);
        double farther = ColoredSplash.intensity(0, 3, 0, 0, 1, 0, r);
        double grazing = ColoredSplash.intensity(3, 1, 0, 0, 1, 0, r);
        assertTrue(above > farther && farther > 0);
        assertTrue(grazing < ColoredSplash.intensity(0, Math.sqrt(10), 0, 0, 1, 0, r), "Lambert cosine");
        assertEquals(0, ColoredSplash.intensity(0, 6, 0, 0, 1, 0, r));
        assertEquals(0, ColoredSplash.intensity(0, -1, 0, 0, 1, 0, r), "light behind the surface");
        assertTrue(above <= 1);
    }
}
