package dev.physicssaber.entity;

import dev.physicssaber.config.SaberConfig;
import dev.physicssaber.core.fragment.Cutter;
import dev.physicssaber.core.fragment.FragmentShape;
import dev.physicssaber.core.fragment.ThermalModel;
import dev.physicssaber.core.geometry.CutSurfaceStats;
import dev.physicssaber.core.geometry.Plane;
import dev.physicssaber.core.geometry.SurfaceIds;
import dev.physicssaber.core.geometry.TriMesh;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.core.physics.RigidBody;
import dev.physicssaber.network.FragmentStatePayload;
import dev.physicssaber.network.MeshCodec;
import dev.physicssaber.registry.ModEntities;
import dev.physicssaber.server.ServerPhysics;
import io.netty.buffer.Unpooled;
import net.minecraft.core.BlockPos;
import net.minecraft.core.registries.Registries;
import net.minecraft.nbt.CompoundTag;
import net.minecraft.nbt.ListTag;
import net.minecraft.nbt.NbtUtils;
import net.minecraft.nbt.Tag;
import net.minecraft.network.FriendlyByteBuf;
import net.minecraft.network.RegistryFriendlyByteBuf;
import net.minecraft.network.syncher.EntityDataAccessor;
import net.minecraft.network.syncher.EntityDataSerializers;
import net.minecraft.network.syncher.SynchedEntityData;
import net.minecraft.sounds.SoundSource;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.damagesource.DamageSource;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.EntityType;
import net.minecraft.world.entity.ExperienceOrb;
import net.minecraft.world.entity.item.ItemEntity;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.Block;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.AABB;
import net.minecraft.world.phys.Vec3;
import net.neoforged.neoforge.entity.IEntityWithComplexSpawn;
import net.neoforged.neoforge.network.PacketDistributor;
import org.jetbrains.annotations.Nullable;

import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * One independent rigid-body fragment.
 * <p>
 * A fragment's triangles can show several block materials: each triangle's surface id holds an index
 * into the fragment's {@link #palette()} (structure pieces span many blocks). A <b>static</b>
 * fragment is the anchored stub of a block the cut removed: its body never moves, other bodies and
 * entities collide with it, and it is saved with the world in place of the block it replaced.
 * Fragments that never expire (static ones, and pieces whose lifetime class is unlimited) use the
 * saved entity type {@code persistent_fragment}; temporary debris uses {@code fragment}, which is
 * never saved.
 * <p>
 * <b>Server:</b> owns the {@link FragmentShape} (render mesh, collision hull, mass properties), the
 * {@link RigidBody} registered in the level's {@link ServerPhysics}, the thermal state of its cut
 * surfaces (cut serial to creation game time) and its lifetime.
 * <p>
 * <b>Client:</b> receives the mesh, material, thermal table and lifetime once in the spawn data
 * ({@link IEntityWithComplexSpawn}), then a stream of {@link FragmentStatePayload} snapshots which
 * it interpolates with a small fixed delay for smooth rendering. Vanilla movement packets are
 * ignored ({@link #lerpTo}).
 */
public class FragmentEntity extends Entity implements IEntityWithComplexSpawn {
    /** Render this many ticks behind the newest server state so there is always a pair to interpolate. */
    public static final double INTERPOLATION_DELAY_TICKS = 1.5;
    /** Visual shrink before expiry. */
    public static final int DESPAWN_SHRINK_TICKS = 10;
    /** Contact distance within which a piece counts as touching what anchors it. */
    public static final double ANCHOR_MARGIN = 0.02;
    /** Mining progress is forgotten this long after the last hit, like a block you stop digging. */
    public static final int MINING_RESET_TICKS = 100;

    /** Crack overlay stage 0..9 for the client, or -1 when not being mined. */
    private static final EntityDataAccessor<Byte> DATA_CRACK = SynchedEntityData.defineId(FragmentEntity.class, EntityDataSerializers.BYTE);

    private TriMesh mesh = TriMesh.EMPTY;
    private BlockState[] palette = {Blocks.STONE.defaultBlockState()};
    private boolean isStatic;
    /** Block positions ({@code BlockPos#asLong}) a static fragment stands in for. */
    private long[] occupied = new long[0];
    /** Share of the volume made of each palette material (sums to 1); decides the drops. */
    private double[] materialShares = {1.0};
    private double miningProgress; // 0..1
    private long lastMinedTime;
    private final Map<Integer, Long> cutTimes = new HashMap<>();
    @Nullable private List<CutSurfaceStats> cutStats;
    private long birthTime;
    private int lifetimeTicks;
    private float coolSeconds = (float) ThermalModel.DEFAULT_COOL_SECONDS;
    private double volume;
    private double radius; // bounding-sphere radius about the centre of mass; 0 until the mesh is known
    private Quaternion orientation = Quaternion.IDENTITY;

    // Server-only.
    @Nullable private FragmentShape shape;
    @Nullable private RigidBody body;
    private Vector3 initialVelocity = Vector3.ZERO;
    private Vector3 initialAngularVelocity = Vector3.ZERO;
    private boolean lastSentSleeping;

    // Client-only.
    private final StateBuffer states = new StateBuffer();

    public FragmentEntity(EntityType<? extends FragmentEntity> type, Level level) {
        super(type, level);
        this.noPhysics = true;
    }

    /** Server-side factory. {@code lifetimeTicks <= 0} = never expires. */
    public static FragmentEntity create(ServerLevel level, FragmentShape shape, BlockState material, Vector3 position,
                                        Quaternion orientation, Vector3 velocity, Vector3 angularVelocity,
                                        Map<Integer, Long> cutTimes, int lifetimeTicks) {
        return create(level, shape, new BlockState[]{material}, false, new long[0], position, orientation, velocity,
                angularVelocity, cutTimes, lifetimeTicks);
    }

    /**
     * Server-side factory for multi-material and static fragments.
     *
     * @param palette  block states indexed by the material index in each triangle's surface id
     * @param isStatic an immovable anchored stub (always persistent)
     * @param occupied block positions a static fragment replaces ({@code BlockPos#asLong})
     */
    public static FragmentEntity create(ServerLevel level, FragmentShape shape, BlockState[] palette, boolean isStatic,
                                        long[] occupied, Vector3 position, Quaternion orientation, Vector3 velocity,
                                        Vector3 angularVelocity, Map<Integer, Long> cutTimes, int lifetimeTicks) {
        if (palette.length == 0) throw new IllegalArgumentException("empty palette");
        if (isStatic) lifetimeTicks = 0;
        boolean persistent = lifetimeTicks <= 0;
        FragmentEntity e = new FragmentEntity(persistent ? ModEntities.PERSISTENT_FRAGMENT.get() : ModEntities.FRAGMENT.get(), level);
        e.shape = shape;
        e.palette = palette.clone();
        e.isStatic = isStatic;
        e.occupied = occupied.clone();
        e.materialShares = evenShares(palette.length);
        e.setMesh(shape.localMesh());
        e.volume = shape.volume();
        e.orientation = orientation;
        e.initialVelocity = velocity;
        e.initialAngularVelocity = angularVelocity;
        e.birthTime = level.getGameTime();
        e.lifetimeTicks = lifetimeTicks;
        e.coolSeconds = SaberConfig.COOL_SECONDS.get().floatValue();
        // Keep only thermal entries for cut surfaces this piece actually has.
        Set<Integer> present = new HashSet<>();
        for (int t = 0; t < shape.localMesh().triangleCount(); t++) {
            int s = shape.localMesh().surface(t);
            if (SurfaceIds.isCut(s)) present.add(SurfaceIds.cutSerial(s));
        }
        cutTimes.forEach((serial, time) -> { if (present.contains(serial)) e.cutTimes.put(serial, time); });
        e.setPos(position.x(), position.y(), position.z());
        return e;
    }

    private void setMesh(TriMesh m) {
        this.mesh = m;
        this.cutStats = null;
        double r = 0;
        for (int v = 0; v < m.vertexCount(); v++) r = Math.max(r, m.vertex(v).length());
        this.radius = r;
        this.setBoundingBox(makeBoundingBox());
    }

    // ------------------------------------------------------------------ accessors

    public TriMesh mesh() { return mesh; }
    /** The primary material (palette entry 0). */
    public BlockState material() { return palette[0]; }
    public BlockState[] palette() { return palette.clone(); }
    public int paletteSize() { return palette.length; }
    /** Material of palette index {@code i}; out-of-range indices fall back to the primary material. */
    public BlockState material(int i) { return i >= 0 && i < palette.length ? palette[i] : palette[0]; }
    public boolean isStatic() { return isStatic; }
    public long[] occupiedBlocks() { return occupied.clone(); }
    public double volume() { return volume; }
    /** Bounding-sphere radius about the centre of mass. */
    public double boundingRadius() { return radius; }
    public Quaternion orientation() { return orientation; }
    public long birthTime() { return birthTime; }
    public int lifetimeTicks() { return lifetimeTicks; }
    public Map<Integer, Long> cutTimes() { return Collections.unmodifiableMap(cutTimes); }
    /** Area and local centroid of each cut surface (computed once; the mesh never changes after spawn). */
    public List<CutSurfaceStats> cutStats() {
        List<CutSurfaceStats> s = cutStats;
        if (s == null) cutStats = s = CutSurfaceStats.of(mesh);
        return s;
    }
    @Nullable public RigidBody body() { return body; }

    /** Heat (1 hot .. 0 cold) of a cut surface at the given (partial) game time. */
    public double heat(int cutSerial, double gameTime) {
        Long t = cutTimes.get(cutSerial);
        if (t == null) return 0;
        return ThermalModel.heat((gameTime - t) / 20.0, coolSeconds);
    }

    /** Authoritative maximum surface heat (server); clients derive the same value from synced data. */
    public double maxHeat() {
        double now = level().getGameTime(), h = 0;
        for (int serial : cutTimes.keySet()) h = Math.max(h, heat(serial, now));
        return h;
    }

    public int ageTicks() { return (int) (level().getGameTime() - birthTime); }

    // ------------------------------------------------------------------ lifecycle

    @Override
    public void onAddedToLevel() {
        super.onAddedToLevel();
        if (level() instanceof ServerLevel serverLevel && shape != null && body == null) {
            body = shape.createBody(SaberConfig.DENSITY.get(), new Vector3(getX(), getY(), getZ()), orientation);
            body.velocity = initialVelocity;
            body.angularVelocity = initialAngularVelocity;
            body.friction = SaberConfig.FRICTION.get();
            body.restitution = SaberConfig.RESTITUTION.get();
            body.userData = this;
            if (isStatic) body.makeStatic();
            ServerPhysics.get(serverLevel).add(this, body);
        }
    }

    @Override
    public void onRemovedFromLevel() {
        super.onRemovedFromLevel();
        if (level() instanceof ServerLevel serverLevel && body != null) {
            ServerPhysics.get(serverLevel).remove(this, body);
            body = null;
        }
    }

    @Override
    public void tick() {
        super.tick(); // vanilla bookkeeping (void kill etc.); noPhysics means it never moves us
        if (level().isClientSide) {
            StateBuffer.Snapshot s = states.sample(level().getGameTime() - INTERPOLATION_DELAY_TICKS);
            if (s != null) {
                setPos(s.position().x(), s.position().y(), s.position().z());
                orientation = s.orientation();
            }
        } else {
            if (miningProgress > 0 && level().getGameTime() - lastMinedTime > MINING_RESET_TICKS) setMiningProgress(0);
            if (lifetimeTicks > 0 && ageTicks() >= lifetimeTicks) {
                if (SaberConfig.DROP_ON_EXPIRE.get() && level() instanceof ServerLevel serverLevel) {
                    dropMaterials(serverLevel, null, ItemStack.EMPTY);
                }
                discard();
            }
        }
    }

    /** Server: copies the simulated state onto the entity and streams it to tracking clients. */
    public void syncFromBody() {
        if (body == null) return;
        if (isStatic && lastSentSleeping) return; // never moves: the spawn data and one snapshot suffice
        orientation = body.orientation;
        setPos(body.position.x(), body.position.y(), body.position.z());
        boolean sleeping = body.isSleeping();
        long now = level().getGameTime();
        // Awake bodies stream every tick; sleeping ones once on falling asleep plus a slow keyframe.
        if (!sleeping || !lastSentSleeping || now % 40 == 0) {
            PacketDistributor.sendToPlayersTrackingEntity(this, new FragmentStatePayload(getId(), now,
                    body.position.x(), body.position.y(), body.position.z(),
                    (float) orientation.w(), (float) orientation.x(), (float) orientation.y(), (float) orientation.z(), sleeping));
        }
        lastSentSleeping = sleeping;
    }

    /** Client: buffers an authoritative snapshot. */
    public void acceptServerState(FragmentStatePayload p) {
        states.push(p.gameTime(), new Vector3(p.x(), p.y(), p.z()), new Quaternion(p.qw(), p.qx(), p.qy(), p.qz()).normalize());
    }

    /** Client: interpolated render state at the given partial tick. */
    public StateBuffer.Snapshot renderState(float partialTick) {
        StateBuffer.Snapshot s = states.sample(level().getGameTime() + partialTick - INTERPOLATION_DELAY_TICKS);
        return s != null ? s : new StateBuffer.Snapshot(0, new Vector3(getX(), getY(), getZ()), orientation);
    }

    /** 1 normally, shrinking to 0 over the final ticks of the lifetime. */
    public float renderScale(float partialTick) {
        if (lifetimeTicks <= 0) return 1;
        double remaining = lifetimeTicks - (level().getGameTime() - birthTime + partialTick);
        return (float) Math.max(0, Math.min(1, remaining / DESPAWN_SHRINK_TICKS));
    }

    // ------------------------------------------------------------------ cutting

    /**
     * Server: cuts this fragment with a world-space plane. On success the fragment is replaced by
     * one new fragment per connected piece (each a new temporary entity whose lifetime starts now).
     *
     * @return the new fragments, or an empty list if the plane misses
     */
    public List<FragmentEntity> cut(Plane worldPlane, int cutSerial) {
        if (!(level() instanceof ServerLevel serverLevel) || body == null || shape == null || isRemoved()) return List.of();
        List<Cutter.Piece> pieces = Cutter.cut(shape, body.position, body.orientation, body.velocity, body.angularVelocity,
                worldPlane, SurfaceIds.cut(cutSerial), SaberConfig.MIN_FRAGMENT_VOLUME.get());
        if (pieces.isEmpty()) return List.of();
        long now = serverLevel.getGameTime();
        Map<Integer, Long> times = new HashMap<>(cutTimes);
        times.put(cutSerial, now);
        double separation = SaberConfig.SEPARATION_SPEED.get();
        var policy = SaberConfig.lifetimePolicy();
        List<FragmentEntity> created = new ArrayList<>();
        ServerPhysics physics = ServerPhysics.get(serverLevel);
        RigidBody self = body;
        discard();
        for (Cutter.Piece p : pieces) {
            // A piece of an anchored stub stays anchored while it still touches the world or another
            // anchored fragment; a piece cut clean off it comes loose.
            boolean anchored = isStatic && physics.world().touches(p.shape().createBody(1, p.position(), p.orientation()),
                    ANCHOR_MARGIN, o -> o != self && o.isStatic());
            Vector3 v = anchored ? Vector3.ZERO : p.velocity().addScaled(worldPlane.normal(), separation * 0.5 * p.side());
            FragmentEntity child = create(serverLevel, p.shape(), palette, anchored, anchored ? occupied : new long[0],
                    p.position(), p.orientation(), v, anchored ? Vector3.ZERO : p.angularVelocity(), times,
                    policy.lifetimeTicks(p.shape().volume()));
            // Material mix is inherited (exact for one material; proportional for mixed pieces).
            child.materialShares = materialShares.clone();
            serverLevel.addFreshEntity(child);
            created.add(child);
        }
        return created;
    }

    // ------------------------------------------------------------------ interaction

    @Override
    public boolean hurt(DamageSource source, float amount) {
        if (level().isClientSide || body == null || isInvulnerableTo(source)) return false;
        Entity attacker = source.getEntity();
        if (attacker == null) return false;
        if (attacker instanceof Player player && source.getDirectEntity() == player && SaberConfig.MINEABLE.get()
                && level() instanceof ServerLevel serverLevel
                && mineHit(serverLevel, player, Math.max(0.1, player.getAttackStrengthScale(0.5f)))) {
            return true;
        }
        if (isStatic) return false;
        Vec3 look = attacker.getLookAngle();
        Vector3 dir = new Vector3(look.x, look.y, look.z).normalize();
        Vec3 eye = attacker.getEyePosition();
        Vector3 eyeV = new Vector3(eye.x, eye.y, eye.z);
        // Hit point: closest point on the view ray to the centre of mass (applies some torque).
        Vector3 toCom = body.position.sub(eyeV);
        Vector3 hit = eyeV.addScaled(dir, toCom.dot(dir));
        body.applyImpulse(dir.scale(body.mass * 3.0).add(0, body.mass * 1.0, 0), hit);
        return true;
    }

    /**
     * Server: one hit with whatever the player holds. Works like digging a block, except the work is
     * done in hits rather than held ticks: each hit adds the tool's dig speed for the piece's main
     * material (enchantments, haste and the wrong-tool penalty included, scaled by the attack cooldown);
     * the piece breaks once that reaches {@code hardness * miningEffort * volume^(2/3)}.
     *
     * @param strength attack cooldown scale 0..1 (vanilla's {@code getAttackStrengthScale}; still valid
     *                 inside {@code hurt} because NeoForge resets the ticker after the attack)
     * @return whether the hit was handled as mining (else the caller pushes the fragment)
     */
    public boolean mineHit(ServerLevel level, Player player, double strength) {
        if (isRemoved()) return false;
        BlockState main = mainMaterial();
        BlockPos pos = blockPosition();
        float hardness = main.getDestroySpeed(level, pos);
        if (hardness < 0) return false; // unbreakable (bedrock...)
        if (isStatic && (!player.mayBuild() || !level.mayInteract(player, pos))) return false;
        ItemStack tool = player.getMainHandItem();
        boolean creative = player.getAbilities().instabuild;
        if (!creative) {
            boolean correct = player.hasCorrectToolForDrops(main, level, pos);
            double speed = player.getDigSpeed(main, pos) * (correct ? 1.0 : 0.3);
            double needed = Math.max(1e-3, hardness * SaberConfig.MINING_EFFORT.get() * Math.pow(Math.max(volume, 0.125), 2.0 / 3.0));
            lastMinedTime = level.getGameTime();
            setMiningProgress(miningProgress + speed * strength / needed);
            if (miningProgress < 1) {
                level.playSound(null, getX(), getY(), getZ(), main.getSoundType(level, pos, player).getHitSound(),
                        SoundSource.BLOCKS, 0.5f, 0.75f);
                if (body != null && !isStatic) body.applyImpulse(new Vector3(0, body.mass * 0.4, 0), body.position);
                return true;
            }
        }
        // Broken: sound and particles of the main material, then the drops (none in creative).
        level.levelEvent(2001, pos, Block.getId(main));
        if (!creative) {
            int blocks = dropMaterials(level, player, tool);
            for (int i = 0; i < Math.max(1, blocks); i++) tool.mineBlock(level, main, pos, player);
        }
        if (body != null && body.worldBounds() != null) {
            // Whatever rests on it (fragments on a stub) falls.
            ServerPhysics.get(level).world().wakeBodiesIn(body.worldBounds().inflate(0.1));
        }
        discard();
        return true;
    }

    /**
     * Server: gives out the items (and experience) for the blocks this fragment is made of. Volume is
     * banked per block state in the level ({@link ServerPhysics#claimDrops}), so two half blocks of
     * stone drop one cobblestone between them. With a player, vanilla's rule applies that some blocks
     * need the right tool to drop anything; without one (lifetime expiry) the loot is what the block
     * drops broken without a tool: stone gives cobblestone, glass nothing.
     *
     * @return whole blocks paid out
     */
    private int dropMaterials(ServerLevel level, @Nullable Player player, ItemStack tool) {
        ServerPhysics physics = ServerPhysics.get(level);
        BlockPos pos = blockPosition();
        int total = 0;
        int[] owed = new int[1];
        for (int i = 0; i < palette.length; i++) {
            BlockState state = palette[i];
            double v = volume * (i < materialShares.length ? materialShares[i] : 0);
            if (v <= 0 || state.isAir()) continue;
            if (player != null && !player.hasCorrectToolForDrops(state, level, pos)) continue;
            for (ItemStack stack : physics.claimDrops(state, v, pos, player, tool, owed)) {
                ItemEntity item = new ItemEntity(level, getX(), getY(), getZ(), stack);
                item.setDefaultPickUpDelay();
                level.addFreshEntity(item);
            }
            total += owed[0];
            if (player != null && owed[0] > 0) {
                int xp = 0;
                for (int k = 0; k < owed[0]; k++) xp += state.getExpDrop(level, pos, null, player, tool);
                if (xp > 0) ExperienceOrb.award(level, position(), xp);
            }
        }
        return total;
    }

    /** The material with the largest share: it decides hardness, the right tool and the sounds. */
    public BlockState mainMaterial() {
        int best = 0;
        for (int i = 1; i < palette.length && i < materialShares.length; i++) if (materialShares[i] > materialShares[best]) best = i;
        return palette[best];
    }

    /** Server: sets the material mix from per-material volumes (any scale), one per palette entry. */
    public void setMaterialVolumes(double[] volumes) {
        double sum = 0;
        for (double v : volumes) sum += Math.max(0, v);
        if (volumes.length != palette.length || !(sum > 0)) {
            materialShares = evenShares(palette.length);
            return;
        }
        materialShares = new double[volumes.length];
        for (int i = 0; i < volumes.length; i++) materialShares[i] = Math.max(0, volumes[i]) / sum;
    }

    /** Volume (cubic blocks) of palette material {@code i} in this fragment. */
    public double materialVolume(int i) {
        return i < materialShares.length ? volume * materialShares[i] : 0;
    }

    public double miningProgress() { return miningProgress; }

    private void setMiningProgress(double p) {
        miningProgress = Math.max(0, Math.min(1, p));
        entityData.set(DATA_CRACK, (byte) (miningProgress <= 0 ? -1 : Math.min(9, (int) (miningProgress * 10))));
    }

    /** Client: crack overlay stage 0..9, or -1. */
    public int crackStage() { return entityData.get(DATA_CRACK); }

    private static double[] evenShares(int n) {
        double[] s = new double[n];
        java.util.Arrays.fill(s, 1.0 / n);
        return s;
    }

    @Override
    public boolean isPickable() { return !isRemoved(); }

    @Override
    public boolean isPushable() { return false; }

    /** Static stubs are solid for players and mobs (with their bounding box), like the block they replace. */
    @Override
    public boolean canBeCollidedWith() { return isStatic && !isRemoved(); }

    /** Vanilla movement packets are ignored: fragments follow the mod's interpolated state stream. */
    @Override
    public void lerpTo(double x, double y, double z, float yRot, float xRot, int steps) {}

    @Override
    protected AABB makeBoundingBox() {
        if (radius <= 0) return super.makeBoundingBox();
        if (isStatic) {
            // Exact bounds: a static fragment is collided with, and it never rotates after spawning.
            double minX = Double.POSITIVE_INFINITY, minY = minX, minZ = minX, maxX = -minX, maxY = -minX, maxZ = -minX;
            for (int v = 0; v < mesh.vertexCount(); v++) {
                Vector3 w = orientation.rotate(mesh.vertex(v));
                minX = Math.min(minX, w.x()); minY = Math.min(minY, w.y()); minZ = Math.min(minZ, w.z());
                maxX = Math.max(maxX, w.x()); maxY = Math.max(maxY, w.y()); maxZ = Math.max(maxZ, w.z());
            }
            return new AABB(getX() + minX, getY() + minY, getZ() + minZ, getX() + maxX, getY() + maxY, getZ() + maxZ);
        }
        double r = radius;
        return new AABB(getX() - r, getY() - r, getZ() - r, getX() + r, getY() + r, getZ() + r);
    }

    @Override
    public boolean shouldRenderAtSqrDistance(double distSq) {
        double d = Math.max(radius * 64.0, 48.0);
        return distSq < d * d;
    }

    // ------------------------------------------------------------------ persistence & spawn sync

    @Override
    protected void defineSynchedData(SynchedEntityData.Builder builder) {
        builder.define(DATA_CRACK, (byte) -1);
    }

    /**
     * Only the {@code persistent_fragment} type is saved ({@code fragment} is {@code noSave()}). The
     * palette is stored as block state NBT so it survives registry id changes; the entity position
     * (vanilla's {@code Pos}) is the centre of mass.
     */
    @Override
    protected void addAdditionalSaveData(CompoundTag tag) {
        FriendlyByteBuf buf = new FriendlyByteBuf(Unpooled.buffer());
        try {
            MeshCodec.write(buf, mesh);
            byte[] bytes = new byte[buf.readableBytes()];
            buf.readBytes(bytes);
            tag.putByteArray("Mesh", bytes);
        } finally {
            buf.release();
        }
        ListTag pal = new ListTag();
        for (BlockState state : palette) pal.add(NbtUtils.writeBlockState(state));
        tag.put("Palette", pal);
        tag.putBoolean("Static", isStatic);
        tag.putLongArray("Occupied", occupied);
        ListTag shares = new ListTag();
        for (double d : materialShares) shares.add(net.minecraft.nbt.DoubleTag.valueOf(d));
        tag.put("MaterialShares", shares);
        Quaternion q = body != null ? body.orientation : orientation;
        tag.putDouble("QW", q.w());
        tag.putDouble("QX", q.x());
        tag.putDouble("QY", q.y());
        tag.putDouble("QZ", q.z());
        ListTag cuts = new ListTag();
        cutTimes.forEach((serial, time) -> {
            CompoundTag c = new CompoundTag();
            c.putInt("Serial", serial);
            c.putLong("Time", time);
            cuts.add(c);
        });
        tag.put("Cuts", cuts);
        tag.putLong("Birth", birthTime);
        tag.putInt("Lifetime", lifetimeTicks);
        tag.putFloat("CoolSeconds", coolSeconds);
    }

    @Override
    protected void readAdditionalSaveData(CompoundTag tag) {
        if (!tag.contains("Mesh")) return;
        TriMesh m;
        FriendlyByteBuf buf = new FriendlyByteBuf(Unpooled.wrappedBuffer(tag.getByteArray("Mesh")));
        try {
            m = MeshCodec.read(buf);
        } finally {
            buf.release();
        }
        ListTag pal = tag.getList("Palette", Tag.TAG_COMPOUND);
        BlockState[] states = new BlockState[Math.max(1, pal.size())];
        states[0] = Blocks.STONE.defaultBlockState();
        for (int i = 0; i < pal.size(); i++) states[i] = NbtUtils.readBlockState(level().holderLookup(Registries.BLOCK), pal.getCompound(i));
        palette = states;
        isStatic = tag.getBoolean("Static");
        occupied = tag.getLongArray("Occupied");
        ListTag shares = tag.getList("MaterialShares", Tag.TAG_DOUBLE);
        double[] vols = new double[shares.size()];
        for (int i = 0; i < vols.length; i++) vols[i] = shares.getDouble(i);
        setMaterialVolumes(vols); // even split when absent or mismatched (older saves)
        orientation = new Quaternion(tag.getDouble("QW"), tag.getDouble("QX"), tag.getDouble("QY"), tag.getDouble("QZ")).normalize();
        ListTag cuts = tag.getList("Cuts", Tag.TAG_COMPOUND);
        cutTimes.clear();
        for (int i = 0; i < cuts.size(); i++) cutTimes.put(cuts.getCompound(i).getInt("Serial"), cuts.getCompound(i).getLong("Time"));
        birthTime = tag.getLong("Birth");
        lifetimeTicks = tag.getInt("Lifetime");
        coolSeconds = tag.getFloat("CoolSeconds");
        // Positions were stored as floats: recentre exactly on the centre of mass.
        Vector3[] centroid = new Vector3[1];
        shape = FragmentShape.fromMesh(m, centroid);
        Vector3 shift = orientation.rotate(centroid[0]);
        volume = shape.volume();
        setMesh(shape.localMesh());
        setPos(getX() + shift.x(), getY() + shift.y(), getZ() + shift.z());
    }

    @Override
    public void writeSpawnData(RegistryFriendlyByteBuf buf) {
        MeshCodec.write(buf, mesh);
        buf.writeVarInt(palette.length);
        for (BlockState state : palette) buf.writeVarInt(Block.getId(state));
        buf.writeBoolean(isStatic);
        buf.writeVarInt(cutTimes.size());
        cutTimes.forEach((serial, time) -> {
            buf.writeVarInt(serial);
            buf.writeVarLong(time);
        });
        buf.writeVarLong(birthTime);
        buf.writeVarInt(lifetimeTicks);
        buf.writeFloat(coolSeconds);
        buf.writeDouble(volume);
        Quaternion q = body != null ? body.orientation : orientation;
        Vector3 p = body != null ? body.position : new Vector3(getX(), getY(), getZ());
        buf.writeVarLong(level().getGameTime());
        buf.writeDouble(p.x());
        buf.writeDouble(p.y());
        buf.writeDouble(p.z());
        buf.writeFloat((float) q.w());
        buf.writeFloat((float) q.x());
        buf.writeFloat((float) q.y());
        buf.writeFloat((float) q.z());
    }

    @Override
    public void readSpawnData(RegistryFriendlyByteBuf buf) {
        TriMesh m = MeshCodec.read(buf);
        int paletteSize = buf.readVarInt();
        if (paletteSize < 1 || paletteSize > SurfaceIds.MAX_MATERIAL + 1) throw new IllegalArgumentException("bad palette size " + paletteSize);
        BlockState[] received = new BlockState[paletteSize];
        for (int i = 0; i < paletteSize; i++) received[i] = Block.stateById(buf.readVarInt());
        palette = received;
        isStatic = buf.readBoolean();
        setMesh(m);
        int n = buf.readVarInt();
        for (int i = 0; i < n; i++) cutTimes.put(buf.readVarInt(), buf.readVarLong());
        birthTime = buf.readVarLong();
        lifetimeTicks = buf.readVarInt();
        coolSeconds = buf.readFloat();
        volume = buf.readDouble();
        long time = buf.readVarLong();
        Vector3 p = new Vector3(buf.readDouble(), buf.readDouble(), buf.readDouble());
        orientation = new Quaternion(buf.readFloat(), buf.readFloat(), buf.readFloat(), buf.readFloat()).normalize();
        states.push(time, p, orientation);
        setPos(p.x(), p.y(), p.z());
        setOldPosAndRot();
    }
}
