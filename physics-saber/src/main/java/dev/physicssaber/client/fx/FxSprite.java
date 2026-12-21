package dev.physicssaber.client.fx;

import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.core.fx.Flipbook;
import net.minecraft.resources.ResourceLocation;

/**
 * The hand-drawn effect sprite sheets (art/fx, imported by tools/import_fx_sprites.py): strips of
 * 8 frames of 256x256 pixels. Anchors and angles were measured from the drawings: the anchor is the
 * pixel placed on the effect's position, the base angle is the direction of the drawing's main
 * line on screen (radians, counter-clockwise from right, y up), and {@code span} is the length of
 * that line in pixels, used to size the sprite in the world.
 */
public enum FxSprite {
    /** Expanding red ring with a white-hot centre. Span: the ring's largest diameter. */
    FLASH("flash", 128, 127, 0, 118, false, Flipbook.FLASH),
    /** Spark spray fanning upwards from the anchor. Span: the full cell width, reached at the end. */
    SPARKS("sparks", 128, 148, Math.PI / 2, 256, false, Flipbook.SPARKS),
    /** Thin cut line with a white core. */
    SLASH_LINE("slash_line", 133.3f, 123.5f, Math.toRadians(34.4), 173, true, Flipbook.SLASH_LINE),
    /** Four-point starburst, long arm nearly horizontal, black ink spikes between the arms. */
    BURST_CROSS("burst_cross", 127.5f, 127.4f, Math.toRadians(-8.9), 210, true, Flipbook.BURST),
    /** Diagonal starburst: one long slash line through a small burst with black ink spikes. */
    BURST_DIAGONAL("burst_diagonal", 129.5f, 126f, Math.toRadians(34.2), 165, true, Flipbook.BURST),
    /** Crescent slash trail bowing upwards; span is the chord between its tips. */
    CRESCENT("crescent", 149, 78, Math.toRadians(-1.0), 163, true, Flipbook.CRESCENT);

    public static final int CELL = 256;

    public final ResourceLocation texture;
    /** Premultiplied copy for the additive, emissive layer. */
    public final ResourceLocation glowTexture;
    public final float anchorX, anchorY;
    public final double baseAngle;
    public final float span;
    /** The drawing reads the same turned half a turn (a line rather than an arrow). */
    public final boolean halfTurnSymmetric;
    public final Flipbook flipbook;

    FxSprite(String name, float anchorX, float anchorY, double baseAngle, float span, boolean halfTurnSymmetric, Flipbook flipbook) {
        this.texture = ResourceLocation.fromNamespaceAndPath(PhysicsSaber.MOD_ID, "textures/fx/sprite_" + name + ".png");
        this.glowTexture = ResourceLocation.fromNamespaceAndPath(PhysicsSaber.MOD_ID, "textures/fx/sprite_" + name + "_glow.png");
        this.anchorX = anchorX;
        this.anchorY = anchorY;
        this.baseAngle = baseAngle;
        this.span = span;
        this.halfTurnSymmetric = halfTurnSymmetric;
        this.flipbook = flipbook;
    }
}
