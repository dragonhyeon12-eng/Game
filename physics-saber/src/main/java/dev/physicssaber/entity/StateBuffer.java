package dev.physicssaber.entity;

import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;

/**
 * Client-side ring buffer of authoritative snapshots (server game time, position, orientation).
 * {@link #sample} interpolates between the two snapshots bracketing the requested time
 * (lerp for position, slerp for orientation) and holds the newest one if time runs ahead.
 */
public final class StateBuffer {
    public record Snapshot(double time, Vector3 position, Quaternion orientation) {}

    private final Snapshot[] ring = new Snapshot[32];
    private int count;
    private int head; // index of newest

    public void push(double time, Vector3 position, Quaternion orientation) {
        if (count > 0 && time <= ring[head].time) {
            if (time == ring[head].time) ring[head] = new Snapshot(time, position, orientation);
            return; // out-of-order packet: drop
        }
        head = (head + 1) % ring.length;
        ring[head] = new Snapshot(time, position, orientation);
        if (count < ring.length) count++;
    }

    public boolean isEmpty() { return count == 0; }

    public Snapshot newest() { return count == 0 ? null : ring[head]; }

    public Snapshot sample(double time) {
        if (count == 0) return null;
        Snapshot newer = ring[head];
        if (time >= newer.time) return newer;
        for (int i = 1; i < count; i++) {
            Snapshot older = ring[(head - i + ring.length) % ring.length];
            if (older.time <= time) {
                double t = (time - older.time) / (newer.time - older.time);
                return new Snapshot(time, older.position.lerp(newer.position, t), older.orientation.slerp(newer.orientation, t));
            }
            newer = older;
        }
        return newer; // older than everything buffered
    }
}
