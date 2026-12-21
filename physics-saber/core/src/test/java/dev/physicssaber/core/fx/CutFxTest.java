package dev.physicssaber.core.fx;

import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class CutFxTest {
    @Test
    void slashArcIsTaperedAndBowsThroughTheCut() {
        SlashArc arc = SlashArc.forCut(0.7);
        assertEquals(0, arc.width(-1), 1e-12);
        assertEquals(0, arc.width(1), 1e-12);
        assertEquals(arc.maxWidth(), arc.width(0), 1e-12);
        assertTrue(arc.width(0.5) < arc.width(0.2));
        assertTrue(arc.halfLength() > 0.7, "trail extends beyond the cut cross-section");
        // Centreline: symmetric bow, the middle offset by +sag/2 and the tips by -sag/2.
        assertEquals(arc.sag() / 2, arc.b(0), 1e-12);
        assertEquals(-arc.sag() / 2, arc.b(1), 1e-12);
        assertEquals(arc.b(-0.4), arc.b(0.4), 1e-12);
        // Slope matches a finite difference.
        double h = 1e-6, u = 0.3;
        double fd = (arc.b(u + h) - arc.b(u - h)) / (arc.a(u + h) - arc.a(u - h));
        assertEquals(fd, arc.slope(u), 1e-6);
    }

    @Test
    void starburstHasMainAxisCrossAndSecondarySpikes() {
        double main = 0.6;
        List<ImpactPattern.Spike> s = ImpactPattern.spikes(main, 42);
        assertEquals(4 + ImpactPattern.SECONDARY_SPIKES, s.size());
        double longest = s.stream().mapToDouble(ImpactPattern.Spike::length).max().orElseThrow();
        assertEquals(longest, s.get(0).length());
        assertEquals(main, s.get(0).angle(), 1e-12);
        assertEquals(main + Math.PI, s.get(1).angle(), 1e-12);
        for (int i = 4; i < s.size(); i++) assertTrue(s.get(i).length() < s.get(2).length() + 1e-9, "secondaries stay short");
        assertEquals(s, ImpactPattern.spikes(main, 42), "deterministic for a seed");
    }

    @Test
    void timingIsFrontLoadedAndEnds() {
        assertEquals(1, FxTiming.screenFade(0));
        assertEquals(1, FxTiming.screenFade(FxTiming.SCREEN_HOLD));
        assertEquals(0, FxTiming.screenFade(FxTiming.SCREEN_LIFE));
        assertEquals(1, FxTiming.burstFade(0));
        assertEquals(0, FxTiming.burstFade(FxTiming.BURST_LIFE));
        assertEquals(0, FxTiming.slashReveal(0));
        assertEquals(1, FxTiming.slashReveal(FxTiming.SLASH_DRAW));
        assertEquals(0, FxTiming.slashFade(FxTiming.SLASH_LIFE));
        double prev = 2;
        for (double t = 0; t < FxTiming.BURST_LIFE; t += 0.1) {
            double f = FxTiming.burstFade(t);
            assertTrue(f <= prev + 1e-12);
            prev = f;
        }
        assertTrue(FxTiming.burstScale(FxTiming.BURST_LIFE) > FxTiming.burstScale(0));
    }
}
