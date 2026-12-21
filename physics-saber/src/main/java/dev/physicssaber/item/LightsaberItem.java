package dev.physicssaber.item;

import net.minecraft.core.BlockPos;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.Item;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.state.BlockState;

/**
 * The lightsaber. It never breaks blocks the vanilla way: a swing (attack key) is sent to the server
 * as a {@code SaberSwingPayload}, and the server cuts real geometry along the blade plane
 * ({@code SaberCutService}). Striking a living entity is an ordinary melee hit.
 */
public class LightsaberItem extends Item {
    public LightsaberItem(Properties properties) {
        super(properties);
    }

    /** No vanilla block breaking, in survival or creative: the blade cuts instead. */
    @Override
    public boolean canAttackBlock(BlockState state, Level level, BlockPos pos, Player player) {
        return false;
    }

    @Override
    public boolean isFoil(ItemStack stack) {
        return false;
    }

    public static boolean isHeldBy(Player player) {
        return player.getMainHandItem().getItem() instanceof LightsaberItem;
    }
}
