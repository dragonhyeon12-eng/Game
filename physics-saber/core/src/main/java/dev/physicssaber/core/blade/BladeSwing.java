package dev.physicssaber.core.blade;

import dev.physicssaber.core.geometry.Plane;
import dev.physicssaber.core.math.Vector3;

import java.util.ArrayList;
import java.util.List;

/**
 * Geometry of one lightsaber swing.
 * <p>
 * The blade sweeps a flat fan. It starts at the player's eye, contains the view direction, and runs
 * along the direction the swing travels on screen. That fan lies in the cut plane, and the plane
 * passes through the eye. Only geometry within {@code reach} of the eye and within {@code halfArc}
 * of the view direction (measured in the plane) can be reached.
 *
 * @param eye     eye position (world)
 * @param look    unit view direction
 * @param travel  unit direction the blade travels, in the plane and perpendicular to {@code look}
 * @param plane   the cut plane: contains {@code eye}, {@code look} and {@code travel}
 * @param reach   blade reach from the eye, in blocks
 * @param halfArc half of the swing's angular range, in radians
 */
public record BladeSwing(Vector3 eye, Vector3 look, Vector3 travel, Plane plane, double reach, double halfArc) {

    /**
     * Builds a swing from the on-screen swing direction.
     *
     * @param screenAngle direction the blade travels on screen, in radians, counter-clockwise from
     *                    screen-right (0 = left-to-right, pi/2 = upward)
     */
    public static BladeSwing fromScreenAngle(Vector3 eye, Vector3 look, double screenAngle, double reach, double halfArc) {
        Vector3 f = look.normalize();
        Vector3[] basis = screenBasis(f);
        Vector3 travel = basis[0].scale(Math.cos(screenAngle)).add(basis[1].scale(Math.sin(screenAngle))).normalize();
        Vector3 normal = f.cross(travel).normalize();
        return new BladeSwing(eye, f, travel, Plane.throughPoint(normal, eye), reach, halfArc);
    }

    /**
     * Screen right and screen up for a view direction, as the camera shows them: right is horizontal,
     * and up is perpendicular to the view. Looking straight up or down, world +X stands in for right.
     */
    public static Vector3[] screenBasis(Vector3 look) {
        Vector3 f = look.normalize();
        Vector3 right = f.cross(Vector3.UNIT_Y);
        right = right.lengthSquared() < 1e-8 ? Vector3.UNIT_X : right.normalize();
        Vector3 up = right.cross(f).normalize();
        return new Vector3[]{right, up};
    }

    /**
     * On-screen direction of a change in view rotation, as used for swings driven by mouse movement.
     * Turning right (yaw increases) moves the view right; looking up (pitch decreases in Minecraft)
     * moves it up. Returns NaN when the motion is too small to have a direction.
     *
     * @param deltaYaw   yaw change in degrees (Minecraft convention, increases turning right)
     * @param deltaPitch pitch change in degrees (Minecraft convention, increases looking down)
     * @param minDegrees smallest total motion that counts as a swing direction
     */
    public static double screenAngleOfMotion(double deltaYaw, double deltaPitch, double minDegrees) {
        double dx = deltaYaw, dy = -deltaPitch;
        if (dx * dx + dy * dy < minDegrees * minDegrees) return Double.NaN;
        return Math.atan2(dy, dx);
    }

    /** Unit vector in the plane, perpendicular to {@code look}, on the side the blade travels to. */
    public Vector3 side() {
        return travel;
    }

    /** Direction of the blade at angle {@code a} from the view direction, within the plane. */
    public Vector3 direction(double a) {
        return look.scale(Math.cos(a)).add(travel.scale(Math.sin(a))).normalize();
    }

    /**
     * Whether {@code point} lies within the swept fan: close enough to the plane, within reach,
     * and within the arc.
     */
    public boolean inFan(Vector3 point, double planeTolerance) {
        if (Math.abs(plane.signedDistance(point)) > planeTolerance) return false;
        Vector3 d = point.sub(eye);
        double along = d.dot(look), across = d.dot(travel);
        double dist = Math.sqrt(along * along + across * across);
        if (dist > reach) return false;
        if (dist < 1e-9) return true;
        return Math.abs(Math.atan2(across, along)) <= halfArc;
    }

    /**
     * Ray directions covering the fan so that neighbouring rays are at most {@code spacing} apart
     * at full reach.
     */
    public List<Vector3> fan(double spacing) {
        int n = Math.max(2, (int) Math.ceil(2 * halfArc * reach / spacing) + 1);
        List<Vector3> out = new ArrayList<>(n);
        for (int i = 0; i < n; i++) out.add(direction(-halfArc + 2 * halfArc * i / (n - 1)));
        return out;
    }
}
