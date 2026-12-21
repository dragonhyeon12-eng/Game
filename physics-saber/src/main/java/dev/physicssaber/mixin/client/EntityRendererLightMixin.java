package dev.physicssaber.mixin.client;

import com.llamalad7.mixinextras.injector.ModifyReturnValue;
import dev.physicssaber.client.DynamicLights;
import net.minecraft.client.renderer.entity.EntityRenderer;
import net.minecraft.core.BlockPos;
import net.minecraft.world.entity.Entity;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;

/** Entities (mobs, players, items, fragments) standing near a hot cut are lit by it. */
@Mixin(EntityRenderer.class)
abstract class EntityRendererLightMixin {
    @ModifyReturnValue(method = "getBlockLightLevel", at = @At("RETURN"))
    private int physicssaber$addDynamicLight(int level, Entity entity, BlockPos pos) {
        return Math.max(level, DynamicLights.levelAt(pos));
    }
}
