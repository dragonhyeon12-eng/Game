package dev.physicssaber.core.fragment;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class NeonGlowTest {
    private static final GlowStyle NEON = GlowStyle.NEON;

    @Test
    void isTheDefaultStyle() {
        assertArrayEquals(NEON.glow(0.6), ThermalModel.glowColor(0.6), 1e-6f);
    }

    @Test
    void saturatedRedThroughMostOfTheCooling() {
        for (double h = 0.02; h <= 0.75; h += 0.01) {
            float[] c = NEON.hue(h);
            assertEquals(1f, c[0], 1e-6f);
            assertTrue(c[1] < 0.05 && c[2] < 0.08, "not saturated red at heat " + h);
        }
    }

    @Test
    void freshCutHasBlownOutCore() {
        float[] c = NEON.hue(1);
        assertEquals(1f, c[0], 1e-6f);
        assertTrue(c[1] > 0.1 && c[2] > 0.1 && c[1] < 0.25, "expected a hot-pink (still red) glow");
        assertTrue(c[1] < c[0]);
    }

    @Test
    void fullBrightnessForMostOfTheCoolingThenFadesToBlack() {
        assertEquals(1, NEON.emission(1), 1e-9);
        assertEquals(1, NEON.emission(0.35), 1e-9);
        assertEquals(0, NEON.emission(0), 1e-9);
        // Heat 0.35 is reached ~60% of the way through cooling, so the cut is at full brightness for ~4 s
        // of the default 6.5 s.
        assertTrue(ThermalModel.heat(0.6 * 6.5, 6.5) > 0.35 - 1e-3);
        double prev = -1;
        for (int i = 0; i <= 1000; i++) {
            double e = NEON.emission(i / 1000.0);
            assertTrue(e >= prev - 1e-12);
            prev = e;
        }
        float[] cold = NEON.glow(0);
        assertEquals(0, cold[0] + cold[1] + cold[2], 1e-9);
    }

    @Test
    void cutCentreIsWhiteHotThenTurnsRedThenBlack() {
        float[] fresh = NEON.core(1);
        assertArrayEquals(new float[]{1, 1, 1}, fresh, 1e-6f);
        float[] mid = NEON.core(0.45);
        assertEquals(1, mid[1], 1e-6f); // still white at the start of the transition
        float[] red = NEON.core(0.2);
        assertTrue(red[0] > 0.5, "still glowing");
        assertTrue(red[1] / red[0] < 0.05 && red[2] / red[0] < 0.08, "should be neon red once the white fades");
        float[] cold = NEON.core(0);
        assertEquals(0, cold[0] + cold[1] + cold[2], 1e-9);
        // The glow around it (halo, cast light) stays red even while the centre is white.
        assertTrue(NEON.glow(1)[1] < 0.25);
    }

    @Test
    void blackBodyCoreIsItsGlow() {
        assertArrayEquals(GlowStyle.BLACKBODY.glow(0.8), GlowStyle.BLACKBODY.core(0.8), 1e-6f);
    }

    @Test
    void neonIsBrighterThanBlackBodyMidCooling() {
        assertTrue(NEON.emission(0.4) > GlowStyle.BLACKBODY.emission(0.4));
    }
}
