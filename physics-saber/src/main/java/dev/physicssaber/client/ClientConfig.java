package dev.physicssaber.client;

import dev.physicssaber.client.fx.EffectStyle;
import dev.physicssaber.core.fragment.GlowStyle;
import net.neoforged.neoforge.common.ModConfigSpec;

/** Client-side visual settings (physicssaber-client.toml). Nothing here affects the simulation. */
public final class ClientConfig {
    public static final ModConfigSpec SPEC;
    public static final ModConfigSpec.BooleanValue DYNAMIC_LIGHTS;
    public static final ModConfigSpec.DoubleValue LIGHT_INTENSITY;
    public static final ModConfigSpec.IntValue MAX_LIGHT_SOURCES;
    public static final ModConfigSpec.BooleanValue EMISSIVE_OVERLAY;
    public static final ModConfigSpec.EnumValue<GlowStyle> GLOW_STYLE;
    public static final ModConfigSpec.BooleanValue GLOW_HALO;
    public static final ModConfigSpec.BooleanValue COLORED_LIGHT;
    public static final ModConfigSpec.BooleanValue CUT_EFFECTS;
    public static final ModConfigSpec.BooleanValue SCREEN_IMPACT_FRAME;
    public static final ModConfigSpec.EnumValue<EffectStyle> EFFECT_STYLE;

    static {
        ModConfigSpec.Builder b = new ModConfigSpec.Builder();
        b.push("lighting");
        DYNAMIC_LIGHTS = b.comment("Hot cut surfaces cast real block light onto the world and nearby entities.",
                        "Works with vanilla, Sodium and Iris shader packs (the light goes through the lightmap).")
                .define("dynamicLights", true);
        LIGHT_INTENSITY = b.comment("Multiplier on the light level emitted by hot cuts (15 = torch-bright at 1.0).")
                .defineInRange("intensity", 1.0, 0.0, 2.0);
        MAX_LIGHT_SOURCES = b.comment("At most this many fragments emit light at once (brightest win).",
                        "Each change of a source rebuilds the chunk sections it reaches.")
                .defineInRange("maxSources", 48, 1, 256);
        EMISSIVE_OVERLAY = b.comment("Draw an additive emissive layer over hot cuts. Shader packs render it",
                        "through their emissive (spider-eyes) program, so the glow blooms.")
                .define("emissiveOverlay", true);
        GLOW_STYLE = b.comment("NEON: overdriven neon red that stays at full brightness for most of the cooling.",
                        "BLACKBODY: physically based incandescence (orange -> deep red -> char).")
                .defineEnum("glowStyle", GlowStyle.NEON);
        GLOW_HALO = b.comment("Soft additive halo around hot cuts (stand-in for bloom in vanilla rendering).")
                .define("glowHalo", true);
        COLORED_LIGHT = b.comment("Tint the surfaces a hot cut lights with its glow colour (e.g. neon red).",
                        "The lightmap itself has no colour, so this is drawn as an additive layer on nearby block faces.")
                .define("coloredLight", true);
        b.pop();
        b.push("effects");
        CUT_EFFECTS = b.comment("Slash trail, impact starburst, sparks and smoke when something is cut.")
                .define("cutEffects", true);
        EFFECT_STYLE = b.comment("SPRITES: hand-drawn animated sprites (default). PROCEDURAL: generated geometry.")
                .defineEnum("effectStyle", EffectStyle.SPRITES);
        SCREEN_IMPACT_FRAME = b.comment("Brief full-screen impact frame (darkened frame with red streaks) for nearby cuts.",
                        "It flashes; turn it off if flashing effects bother you.")
                .define("screenImpactFrame", true);
        b.pop();
        SPEC = b.build();
    }

    private ClientConfig() {}

    public static boolean dynamicLights() { return SPEC.isLoaded() ? DYNAMIC_LIGHTS.get() : DYNAMIC_LIGHTS.getDefault(); }
    public static double intensity() { return SPEC.isLoaded() ? LIGHT_INTENSITY.get() : LIGHT_INTENSITY.getDefault(); }
    public static int maxSources() { return SPEC.isLoaded() ? MAX_LIGHT_SOURCES.get() : MAX_LIGHT_SOURCES.getDefault(); }
    public static GlowStyle glowStyle() {
        String forced = System.getProperty("physicssaber.glowStyle");
        if (forced != null) return GlowStyle.valueOf(forced.toUpperCase(java.util.Locale.ROOT));
        return SPEC.isLoaded() ? GLOW_STYLE.get() : GLOW_STYLE.getDefault();
    }
    public static boolean coloredLight() { return SPEC.isLoaded() ? COLORED_LIGHT.get() : COLORED_LIGHT.getDefault(); }
    public static boolean glowHalo() { return SPEC.isLoaded() ? GLOW_HALO.get() : GLOW_HALO.getDefault(); }
    public static boolean cutEffects() { return SPEC.isLoaded() ? CUT_EFFECTS.get() : CUT_EFFECTS.getDefault(); }
    public static EffectStyle effectStyle() {
        String forced = System.getProperty("physicssaber.effectStyle");
        if (forced != null) {
            try { return EffectStyle.valueOf(forced.toUpperCase(java.util.Locale.ROOT)); } catch (IllegalArgumentException ignored) {}
        }
        return SPEC.isLoaded() ? EFFECT_STYLE.get() : EFFECT_STYLE.getDefault();
    }
    public static boolean screenImpactFrame() {
        if ("false".equalsIgnoreCase(System.getProperty("physicssaber.screenImpactFrame"))) return false;
        return SPEC.isLoaded() ? SCREEN_IMPACT_FRAME.get() : SCREEN_IMPACT_FRAME.getDefault();
    }
    public static boolean emissiveOverlay() { return SPEC.isLoaded() ? EMISSIVE_OVERLAY.get() : EMISSIVE_OVERLAY.getDefault(); }
}
