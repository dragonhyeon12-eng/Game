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
import net.minecraft.nbt.CompoundTag;
import net.minecraft.network.RegistryFriendlyByteBuf;
import net.minecraft.network.syncher.SynchedEntityData;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.damagesource.DamageSource;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.EntityType;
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

    private TriMesh mesh = TriMesh.EMPTY;
    private BlockState material = Blocks.STONE.defaultBlockState();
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
        FragmentEntity e = new FragmentEntity(ModEntities.FRAGMENT.get(), level);
        e.shape = shape;
        e.material = material;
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
    public BlockState material() { return material; }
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
        } else if (lifetimeTicks > 0 && ageTicks() >= lifetimeTicks) {
            discard();
        }
    }

    /** Server: copies the simulated state onto the entity and streams it to tracking clients. */
    public void syncFromBody() {
        if (body == null) return;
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
        discard();
        for (Cutter.Piece p : pieces) {
            Vector3 v = p.velocity().addScaled(worldPlane.normal(), separation * 0.5 * p.side());
            FragmentEntity child = create(serverLevel, p.shape(), material, p.position(), p.orientation(), v,
                    p.angularVelocity(), times, policy.lifetimeTicks(p.shape().volume()));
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

    @Override
    public boolean isPickable() { return !isRemoved(); }

    @Override
    public boolean isPushable() { return false; }

    /** Vanilla movement packets are ignored: fragments follow the mod's interpolated state stream. */
    @Override
    public void lerpTo(double x, double y, double z, float yRot, float xRot, int steps) {}

    @Override
    protected AABB makeBoundingBox() {
        if (radius <= 0) return super.makeBoundingBox();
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
    protected void defineSynchedData(SynchedEntityData.Builder builder) {}

    /** Fragments are temporary: never written to disk (see {@code noSave()} on the entity type). */
    @Override
    protected void readAdditionalSaveData(CompoundTag tag) {}

    @Override
    protected void addAdditionalSaveData(CompoundTag tag) {}

    @Override
    public void writeSpawnData(RegistryFriendlyByteBuf buf) {
        MeshCodec.write(buf, mesh);
        buf.writeVarInt(Block.getId(material));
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
        setMesh(MeshCodec.read(buf));
        material = Block.stateById(buf.readVarInt());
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
