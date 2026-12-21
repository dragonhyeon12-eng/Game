package dev.physicssaber.server;

import dev.physicssaber.core.geometry.CutSurfaceStats;
import dev.physicssaber.core.geometry.Plane;
import dev.physicssaber.core.math.Quaternion;
import dev.physicssaber.core.math.Vector3;
import dev.physicssaber.entity.FragmentEntity;
import dev.physicssaber.network.CutFxPayload;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.phys.Vec3;
import net.neoforged.neoforge.network.PacketDistributor;

import java.util.List;

/** Server side of the cut effects: describes a finished cut to nearby clients. */
public final class CutFx {
    /** Players farther than this do not get the effect (the fragments still arrive normally). */
    public static final double RANGE = 96;

    private CutFx() {}

    /**
     * Sends the effect for one body that was just cut.
     *
     * @param pieces    the fragments created by the cut
     * @param sweepHint direction the cut travelled (e.g. a blade's swing); projected into the plane.
     *                  Null picks "downward along the plane", the natural reading of a free cut.
     */
    public static void emit(ServerLevel level, Plane plane, int cutSerial, List<FragmentEntity> pieces, Vector3 sweepHint) {
        double area = 0, cx = 0, cy = 0, cz = 0;
        record Cap(Vector3 centre, double radius) {}
        java.util.List<Cap> caps = new java.util.ArrayList<>();
        for (FragmentEntity f : pieces) {
            Vec3 p = f.position();
            Quaternion q = f.orientation();
            for (CutSurfaceStats s : f.cutStats()) {
                if (s.serial() != cutSerial) continue;
                Vector3 c = new Vector3(p.x, p.y, p.z).add(q.rotate(s.centroid()));
                caps.add(new Cap(c, s.radius()));
                area += s.area();
                cx += c.x() * s.area(); cy += c.y() * s.area(); cz += c.z() * s.area();
            }
        }
        if (area <= 0) return;
        Vector3 centre = new Vector3(cx / area, cy / area, cz / area);
        double radius = 0;
        for (Cap c : caps) radius = Math.max(radius, c.centre().distance(centre) + c.radius());

        Vector3 n = plane.normal();
        Vector3 sweep = inPlane(sweepHint != null ? sweepHint : new Vector3(0, -1, 0), n);
        if (sweep == null) sweep = inPlane(Vector3.UNIT_X, n);
        if (sweep == null) sweep = inPlane(Vector3.UNIT_Z, n);
        CutFxPayload payload = new CutFxPayload(centre.x(), centre.y(), centre.z(),
                (float) n.x(), (float) n.y(), (float) n.z(),
                (float) sweep.x(), (float) sweep.y(), (float) sweep.z(),
                (float) radius, cutSerial * 31 + pieces.size());
        PacketDistributor.sendToPlayersNear(level, null, centre.x(), centre.y(), centre.z(), RANGE, payload);
    }

    private static Vector3 inPlane(Vector3 v, Vector3 n) {
        Vector3 d = v.sub(n.scale(n.dot(v)));
        return d.length() < 0.2 * v.length() ? null : d.normalize();
    }
}
