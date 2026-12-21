package dev.physicssaber.registry;

import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.entity.FragmentEntity;
import net.minecraft.core.registries.Registries;
import net.minecraft.world.entity.EntityType;
import net.minecraft.world.entity.MobCategory;
import net.neoforged.neoforge.registries.DeferredHolder;
import net.neoforged.neoforge.registries.DeferredRegister;

public final class ModEntities {
    public static final DeferredRegister<EntityType<?>> ENTITY_TYPES = DeferredRegister.create(Registries.ENTITY_TYPE, PhysicsSaber.MOD_ID);

    /**
     * Fragments are temporary and never saved: {@code noSave()}. Position/rotation sync uses the
     * mod's own payload, so vanilla's movement updates are rare ({@code updateInterval}).
     */
    public static final DeferredHolder<EntityType<?>, EntityType<FragmentEntity>> FRAGMENT = ENTITY_TYPES.register("fragment",
            () -> EntityType.Builder.<FragmentEntity>of(FragmentEntity::new, MobCategory.MISC)
                    .sized(0.5f, 0.5f)
                    .noSave()
                    .noSummon()
                    .fireImmune()
                    .clientTrackingRange(8)
                    .updateInterval(20)
                    .build("fragment"));

    /**
     * Fragments that never expire: anchored stubs that replace removed blocks, and pieces whose
     * lifetime class is unlimited. Saved with the chunk (same class, see FragmentEntity's NBT).
     */
    public static final DeferredHolder<EntityType<?>, EntityType<FragmentEntity>> PERSISTENT_FRAGMENT = ENTITY_TYPES.register("persistent_fragment",
            () -> EntityType.Builder.<FragmentEntity>of(FragmentEntity::new, MobCategory.MISC)
                    .sized(0.5f, 0.5f)
                    .noSummon()
                    .fireImmune()
                    .clientTrackingRange(10)
                    .updateInterval(20)
                    .build("persistent_fragment"));

    private ModEntities() {}
}
