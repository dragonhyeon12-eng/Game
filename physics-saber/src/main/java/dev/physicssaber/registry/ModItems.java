package dev.physicssaber.registry;

import dev.physicssaber.PhysicsSaber;
import dev.physicssaber.item.LightsaberItem;
import net.minecraft.world.item.CreativeModeTabs;
import net.minecraft.world.item.Item;
import net.minecraft.world.item.Rarity;
import net.minecraft.world.item.SwordItem;
import net.minecraft.world.item.Tiers;
import net.neoforged.neoforge.event.BuildCreativeModeTabContentsEvent;
import net.neoforged.neoforge.registries.DeferredItem;
import net.neoforged.neoforge.registries.DeferredRegister;

public final class ModItems {
    public static final DeferredRegister.Items ITEMS = DeferredRegister.createItems(PhysicsSaber.MOD_ID);

    /** The lightsaber. Melee stats of a netherite sword when it strikes a mob; cuts geometry otherwise. */
    public static final DeferredItem<LightsaberItem> LIGHTSABER = ITEMS.registerItem("lightsaber", LightsaberItem::new,
            new Item.Properties().stacksTo(1).rarity(Rarity.EPIC).fireResistant()
                    .attributes(SwordItem.createAttributes(Tiers.NETHERITE, 3, -2.4f)));

    private ModItems() {}

    public static void onBuildCreativeTabs(BuildCreativeModeTabContentsEvent event) {
        if (event.getTabKey() == CreativeModeTabs.COMBAT) event.accept(LIGHTSABER);
    }
}
