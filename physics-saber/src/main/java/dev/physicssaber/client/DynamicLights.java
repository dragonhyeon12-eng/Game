package dev.physicssaber.client;

import dev.physicssaber.core.fragment.GlowStyle;
import dev.physicssaber.core.geometry.CutSurfaceStats;
import dev.physicssaber.core.lighting.LightField;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.entity.FragmentEntity;
import dev.physicssaber.entity.StateBuffer;
import it.unimi.dsi.fastutil.ints.Int2ObjectMap;
import it.unimi.dsi.fastutil.ints.Int2ObjectOpenHashMap;
import it.unimi.dsi.fastutil.longs.LongOpenHashSet;
import net.minecraft.client.Minecraft;
import net.minecraft.client.multiplayer.ClientLevel;
import net.minecraft.core.BlockPos;
import net.minecraft.world.entity.Entity;
import net.neoforged.neoforge.client.event.ClientTickEvent;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

/**
 * Client-side dynamic lighting from hot cut surfaces.
 *
 * <p>Every client tick each fragment with a glowing cut becomes a point light. Its luminance comes from the
 * server-synchronised cut times (heat), the configured {@link GlowStyle} emission curve and
 * the cut area; it sits at the area-weighted centroid of the cut faces. The result is published as an
 * immutable {@link LightField}, which two mixins read:
 * <ul>
 *   <li>{@code LevelRenderer.getLightColor(BlockAndTintGetter, BlockState, BlockPos)}, the lightmap
 *       lookup used by vanilla chunk meshing, NeoForge's quad lighters, Sodium's {@code LightDataAccess},
 *       block entities and particles;</li>
 *   <li>{@code EntityRenderer.getBlockLightLevel}, so mobs, players and items near a hot cut are lit.</li>
 * </ul>
 * The light is written into the ordinary lightmap coordinate (UV2) of every vertex, the input shader packs
 * use for block light, which is what makes it work under Iris as well as vanilla.
 *
 * <p>Chunk meshes bake light, so a section is rebuilt only when a source that reaches it appears, moves to
 * another block or changes integer level. Sources are snapped to block centres with integer levels so a
 * rebuild always sees the same field it was scheduled for.
 */
public final class DynamicLights {
    /** Development override: {@code -Dphysicssaber.dynamicLights=false} forces lights off. */
    private static final boolean FORCED_OFF = "false".equalsIgnoreCase(System.getProperty("physicssaber.dynamicLights"));

    private static volatile LightField field = LightField.EMPTY;

    private record Source(int entityId, int bx, int by, int bz, int level) {}

    private static final Int2ObjectMap<Source> active = new Int2ObjectOpenHashMap<>();
    private static ClientLevel trackedLevel;

    private DynamicLights() {}

    public static boolean isEnabled() {
        return !FORCED_OFF && ClientConfig.dynamicLights();
    }

    /** Current dynamic block-light level (0..15) at a position. Safe from any thread. */
    public static int levelAt(BlockPos pos) {
        LightField f = field;
        return f.isEmpty() ? 0 : f.levelAt(pos.getX(), pos.getY(), pos.getZ());
    }

    /** Raises the block-light part of a packed lightmap coordinate to the dynamic level. Any thread. */
    public static int applyTo(int packedLight, BlockPos pos) {
        LightField f = field;
        if (f.isEmpty()) return packedLight;
        int level = f.levelAt(pos.getX(), pos.getY(), pos.getZ());
        if (level == 0) return packedLight;
        int blockCoord = level << 4;
        return (packedLight & 0xFFFF) >= blockCoord ? packedLight : (packedLight & 0xFFFF0000) | blockCoord;
    }

    public static void onClientTick(ClientTickEvent.Post event) {
        Minecraft mc = Minecraft.getInstance();
        ClientLevel level = mc.level;
        if (level != trackedLevel) {
            // World changed or closed: the old sections are gone, nothing to rebuild.
            active.clear();
            field = LightField.EMPTY;
            trackedLevel = level;
        }
        if (level == null) return;
        update(mc, level, isEnabled() ? collect(level) : List.of());
    }

    private static List<Source> collect(ClientLevel level) {
        double intensity = ClientConfig.intensity();
        GlowStyle style = ClientConfig.glowStyle();
        double now = level.getGameTime();
        List<Source> sources = new ArrayList<>();
        for (Entity e : level.entitiesForRendering()) {
            if (!(e instanceof FragmentEntity f) || f.isRemoved()) continue;
            List<CutSurfaceStats> stats = f.cutStats();
            if (stats.isEmpty()) continue;
            float best = 0;
            double wx = 0, wy = 0, wz = 0, wsum = 0;
            for (CutSurfaceStats s : stats) {
                double em = style.emission(f.heat(s.serial(), now));
                if (em <= 0) continue;
                float lum = LightField.luminance(em, s.area(), intensity);
                if (lum <= 0) continue;
                best = Math.max(best, lum);
                wx += s.centroid().x() * lum; wy += s.centroid().y() * lum; wz += s.centroid().z() * lum;
                wsum += lum;
            }
            best *= f.renderScale(0);
            int q = LightField.quantize(best);
            if (q <= 0) continue;
            StateBuffer.Snapshot st = f.renderState(0);
            Quaternion rot = st.orientation();
            Vector3 world = st.position().add(rot.rotate(new Vector3(wx / wsum, wy / wsum, wz / wsum)));
            sources.add(new Source(f.getId(), floor(world.x()), floor(world.y()), floor(world.z()), q));
        }
        int max = ClientConfig.maxSources();
        if (sources.size() > max) {
            sources.sort(Comparator.comparingInt(Source::level).reversed());
            sources = new ArrayList<>(sources.subList(0, max));
        }
        return sources;
    }

    private static void update(Minecraft mc, ClientLevel level, List<Source> sources) {
        LongOpenHashSet dirty = new LongOpenHashSet();
        Int2ObjectMap<Source> next = new Int2ObjectOpenHashMap<>(sources.size());
        for (Source s : sources) {
            next.put(s.entityId(), s);
            Source old = active.get(s.entityId());
            if (s.equals(old)) continue;
            footprint(s, dirty);
            if (old != null) footprint(old, dirty);
        }
        for (Source old : active.values()) {
            if (!next.containsKey(old.entityId())) footprint(old, dirty);
        }
        if (dirty.isEmpty()) return; // field unchanged

        LightField.Builder b = LightField.builder();
        for (Source s : sources) b.add(s.bx() + 0.5, s.by() + 0.5, s.bz() + 0.5, s.level());
        field = b.build();
        active.clear();
        active.putAll(next);

        int minSy = level.getMinSection(), maxSy = level.getMaxSection() - 1;
        var it = dirty.iterator();
        while (it.hasNext()) {
            long key = it.nextLong();
            int sy = LightField.sectionY(key);
            if (sy < minSy || sy > maxSy) continue;
            mc.levelRenderer.setSectionDirty(LightField.sectionX(key), sy, LightField.sectionZ(key));
        }
    }

    private static void footprint(Source s, LongOpenHashSet out) {
        LightField.footprintSections(s.bx() + 0.5, s.by() + 0.5, s.bz() + 0.5, s.level(), out::add);
    }

    private static int floor(double v) {
        return (int) Math.floor(v);
    }
}
