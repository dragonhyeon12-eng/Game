package dev.physicssaber.mixin.client;

import com.llamalad7.mixinextras.injector.ModifyReturnValue;
import dev.physicssaber.client.DynamicLights;
import net.minecraft.client.renderer.LevelRenderer;
import net.minecraft.core.BlockPos;
import net.minecraft.world.level.BlockAndTintGetter;
import net.minecraft.world.level.block.state.BlockState;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;

/**
 * Adds hot-cut dynamic light to the lightmap lookup used by chunk meshing (vanilla, NeoForge's quad
 * lighters and Sodium's LightDataAccess all call this method), block entities and particles.
 * Runs on chunk-builder worker threads, so it only reads an immutable, volatile-published field.
 */
@Mixin(LevelRenderer.class)
abstract class LevelRendererLightMixin {
    @ModifyReturnValue(
            method = "getLightColor(Lnet/minecraft/world/level/BlockAndTintGetter;Lnet/minecraft/world/level/block/state/BlockState;Lnet/minecraft/core/BlockPos;)I",
            at = @At("RETURN"))
    private static int physicssaber$addDynamicLight(int packed, BlockAndTintGetter level, BlockState state, BlockPos pos) {
        return DynamicLights.applyTo(packed, pos);
    }
}
