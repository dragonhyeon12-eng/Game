package dev.physicssaber.core.lighting;

import org.junit.jupiter.api.Test;

import java.util.HashSet;
import java.util.Random;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.*;

class LightFieldTest {
    @Test
    void emptyFieldIsDark() {
        assertTrue(LightField.EMPTY.isEmpty());
        assertEquals(0, LightField.EMPTY.levelAt(0, 0, 0));
        assertSame(LightField.EMPTY, LightField.builder().add(0, 0, 0, 0.2f).build());
    }

    @Test
    void fallsOffOneLevelPerBlock() {
        LightField f = LightField.builder().add(0.5, 64.5, 0.5, 12).build();
        assertEquals(12, f.levelAt(0, 64, 0));
        assertEquals(11, f.levelAt(1, 64, 0));
        assertEquals(7, f.levelAt(0, 64, -5));
        assertEquals(0, f.levelAt(12, 64, 0));
        assertEquals(0, f.levelAt(100, 64, 0));
        // diagonal: distance 3*sqrt(3) ~ 5.2 -> 12 - 5.2 = 6.8 -> 7
        assertEquals(7, f.levelAt(3, 67, 3));
    }

    @Test
    void overlappingSourcesTakeTheMaximum() {
        LightField f = LightField.builder().add(0.5, 0.5, 0.5, 6).add(4.5, 0.5, 0.5, 14).build();
        assertEquals(14, f.levelAt(4, 0, 0));
        assertEquals(10, f.levelAt(0, 0, 0)); // 14 - 4 beats 6
        assertEquals(2, f.size());
    }

    @Test
    void neverExceedsFifteen() {
        LightField f = LightField.builder().add(0.5, 0.5, 0.5, 40).build();
        assertEquals(15, f.levelAt(0, 0, 0));
        assertEquals(15, LightField.quantize(99));
        assertEquals(15, LightField.luminance(1, 100, 5), 1e-6);
    }

    @Test
    void luminanceScalesWithEmissionAndArea() {
        assertEquals(0, LightField.luminance(0, 1, 1));
        assertEquals(15, LightField.luminance(1, 1, 1), 1e-6);
        float big = LightField.luminance(0.6, 1.0, 1), small = LightField.luminance(0.6, 0.01, 1);
        assertTrue(big > small && small > 0);
        assertTrue(LightField.luminance(0.6, 1, 0.5) < big);
    }

    @Test
    void sectionKeysRoundTrip() {
        int[][] cases = {{0, 0, 0}, {-1, -4, -1}, {1875000, 127, -1875000}, {-7, 19, 33}};
        for (int[] c : cases) {
            long k = LightField.sectionKey(c[0], c[1], c[2]);
            assertEquals(c[0], LightField.sectionX(k));
            assertEquals(c[1], LightField.sectionY(k));
            assertEquals(c[2], LightField.sectionZ(k));
        }
    }

    @Test
    void footprintCoversEveryLitBlock() {
        Random rnd = new Random(3);
        for (int trial = 0; trial < 50; trial++) {
            double x = rnd.nextDouble() * 64 - 32, y = rnd.nextDouble() * 64 - 32, z = rnd.nextDouble() * 64 - 32;
            float lum = 1 + rnd.nextFloat() * 14;
            LightField f = LightField.builder().add(x, y, z, lum).build();
            Set<Long> sections = new HashSet<>();
            LightField.footprintSections(x, y, z, lum, sections::add);
            int r = (int) Math.ceil(lum) + 1;
            for (int bx = (int) x - r; bx <= (int) x + r; bx++)
                for (int by = (int) y - r; by <= (int) y + r; by++)
                    for (int bz = (int) z - r; bz <= (int) z + r; bz++)
                        if (f.levelAt(bx, by, bz) > 0)
                            assertTrue(sections.contains(LightField.sectionKey(bx >> 4, by >> 4, bz >> 4)),
                                    "lit block outside footprint at " + bx + "," + by + "," + bz);
        }
    }
}
