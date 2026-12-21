package dev.physicssaber.core.fragment;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class IncandescenceTest {
    @Test
    void coldSurfaceDoesNotGlowAndHottestIsFullBrightness() {
        assertEquals(0, Incandescence.emission(0), 1e-9);
        assertEquals(1, Incandescence.emission(1), 1e-6);
        float[] cold = Incandescence.glow(0);
        assertEquals(0, cold[0] + cold[1] + cold[2], 1e-6);
    }

    @Test
    void stopsGlowingNearTheDraperPoint() {
        // Below ~800 K a black body emits essentially no visible light.
        double heatAt790 = (790 - Incandescence.COLD_KELVIN) / (Incandescence.HOT_KELVIN - Incandescence.COLD_KELVIN);
        assertTrue(Incandescence.emission(heatAt790) < 0.02, "too bright below Draper point");
        double heatAt1000 = (1000 - Incandescence.COLD_KELVIN) / (Incandescence.HOT_KELVIN - Incandescence.COLD_KELVIN);
        assertTrue(Incandescence.emission(heatAt1000) > 0.2, "dull red heat should be visible");
    }

    @Test
    void emissionIsMonotonicInHeat() {
        double prev = -1;
        for (int i = 0; i <= 1000; i++) {
            double e = Incandescence.emission(i / 1000.0);
            assertTrue(e >= prev - 1e-9, "emission decreased at " + i);
            prev = e;
        }
    }

    @Test
    void hueShiftsFromOrangeTowardDeepRedAsItCools() {
        float[] hot = Incandescence.hue(1);
        float[] warm = Incandescence.hue(0.5);
        float[] dull = Incandescence.hue(0.25);
        assertEquals(1, hot[0], 1e-6, "red dominates an incandescent glow");
        assertTrue(hot[1] > warm[1] && warm[1] > dull[1], "green fraction falls as it cools");
        assertTrue(hot[1] > 0.35 && hot[1] < 0.6, "1750 K should read orange, was g=" + hot[1]);
        assertTrue(dull[1] < 0.25, "should be deep red when cool, was g=" + dull[1]);
        assertTrue(hot[2] < 0.1, "no blue at these temperatures");
    }

    @Test
    void blackBodyStyleMatchesIncandescence() {
        assertArrayEquals(Incandescence.glow(0.7), GlowStyle.BLACKBODY.glow(0.7), 1e-6f);
    }
}
