package dev.physicssaber.core.fx;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class FlipbookTest {
    private static final double EPS = 1e-9;

    @Test
    void playsEveryFrameOnceInOrderThenStops() {
        Flipbook fb = new Flipbook(8, 8);
        assertEquals(-1, fb.frameAt(-0.01));
        int last = -1;
        int seen = 0;
        for (double t = 0; t < 8; t += 0.25) {
            int f = fb.frameAt(t);
            assertTrue(f >= last && f <= last + 1, "frames advance one at a time");
            if (f != last) seen++;
            last = f;
        }
        assertEquals(8, seen);
        assertEquals(7, last);
        assertEquals(-1, fb.frameAt(8));
        assertEquals(3, new Flipbook(8, 10).frameAt(5.0 - 1e-6));
    }

    @Test
    void alignsLineSpritesWithTheSmallerTurn() {
        double base = Math.toRadians(34);
        // The same line, drawn either way round, needs no turn at all.
        assertEquals(0, Flipbook.alignRotation(base + Math.PI, base, true), EPS);
        // A horizontal cut turns the sprite back by 34 degrees, not forward by 146.
        assertEquals(Math.toRadians(-34), Flipbook.alignRotation(0, base, true), EPS);
        // Directional sprites take the full turn.
        assertEquals(-Math.PI, Flipbook.alignRotation(base + Math.PI, base, false), EPS);
        for (double t = -7; t < 7; t += 0.37) {
            double r = Flipbook.alignRotation(t, base, true);
            assertTrue(Math.abs(r) <= Math.PI / 2 + EPS);
            double along = Math.cos(base + r - t);
            assertEquals(1, Math.abs(along), 1e-9, "rotated sprite lies along the target line");
        }
    }

    @Test
    void crossForAxisAlignedCutsDiagonalOtherwise() {
        assertTrue(Flipbook.prefersCross(0));
        assertTrue(Flipbook.prefersCross(Math.PI / 2));
        assertTrue(Flipbook.prefersCross(Math.toRadians(-100)));
        assertTrue(Flipbook.prefersCross(Math.toRadians(190)));
        assertFalse(Flipbook.prefersCross(Math.toRadians(45)));
        assertFalse(Flipbook.prefersCross(Math.toRadians(-135)));
        assertFalse(Flipbook.prefersCross(Math.toRadians(30)));
    }
}
