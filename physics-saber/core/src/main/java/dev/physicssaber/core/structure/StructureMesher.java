package dev.physicssaber.core.structure;

import dev.physicssaber.core.geometry.SurfaceIds;
import dev.physicssaber.core.geometry.TriMesh;
import dev.physicssaber.core.geometry.TriMeshBuilder;
import dev.physicssaber.core.math.Vector3;

import java.util.ArrayList;
import java.util.BitSet;
import java.util.List;

/**
 * Builds the closed triangle mesh of a set of parts of a {@link StructureCut} (a free piece or a
 * static remainder), in grid-local coordinates.
 * <p>
 * A face of a part is emitted where the part covers it and no part of the set covers the other side,
 * so faces between parts of the same set disappear and the mesh is the outer boundary of the set.
 * Faces crossed by the plane are split into their two sides along the plane line, using the same
 * intersection point for every face that shares a grid edge, and the section of a split cell becomes
 * the cut face. Every polygon emitted is strictly convex, and all polygons meet edge to edge, so the
 * result is a closed manifold with no T-junctions.
 * <p>
 * Original faces keep their block's material (palette index), face direction and block-local UVs, so the
 * renderer can draw the block's own texture on them; cut faces carry the cut serial and the material
 * they pass through. If both halves of a split cell belong to the set (a slit that did not separate
 * anything), the cell is meshed whole: a zero-width slit would not be a manifold surface.
 */
public final class StructureMesher {
    private StructureMesher() {}

    private record PolyVertex(Vector3 p, double d) {}

    public static TriMesh mesh(StructureCut cut, int[] parts, int cutSerial, MaterialPalette palette) {
        StructureGrid g = cut.grid();
        BitSet in = new BitSet();
        for (int p : parts) in.set(p);
        TriMeshBuilder b = new TriMeshBuilder(true);
        Vector3 n = cut.normal();
        Vector3 e1 = n.anyPerpendicular(), e2 = n.cross(e1);
        BitSet done = new BitSet();
        for (int p : parts) {
            int c = StructureCut.partCell(p);
            if (done.get(c)) continue;
            done.set(c);
            boolean split = cut.isSplit(c);
            boolean hasPos = in.get(c * 2), hasNeg = split && in.get(c * 2 + 1);
            boolean coversPos = hasPos, coversNeg = split ? hasNeg : hasPos;
            int material = palette.indexOf(g.cellMaterial(c));
            int block = g.cellBlock(c);
            int bx = g.blockX(block), by = g.blockY(block), bz = g.blockZ(block);
            for (int dir = 0; dir < 6; dir++) {
                int q = g.neighbour(c, dir);
                boolean qFilled = q >= 0 && g.isFilled(q);
                int fs = cut.faceSide(c, dir);
                List<PolyVertex> poly = facePolygon(cut, c, dir);
                if (fs == 2) {
                    for (int s = 1; s >= -1; s -= 2) {
                        boolean mine = s > 0 ? coversPos : coversNeg;
                        boolean theirs = qFilled && in.get(cut.part(q, s));
                        if (mine && !theirs) emitFace(b, portion(poly, s), dir, material, bx, by, bz);
                    }
                } else if (fs == 0) {
                    boolean theirs = qFilled && in.get(q * 2);
                    if (!hasPos || theirs) continue;
                    if (cut.isSeparatedFace(c, dir)) emitCut(b, points(poly), SurfaceIds.cut(cutSerial, material), e1, e2);
                    else emitFace(b, points(poly), dir, material, bx, by, bz);
                } else {
                    boolean mine = fs > 0 ? coversPos : coversNeg;
                    boolean theirs = qFilled && in.get(cut.part(q, fs));
                    if (mine && !theirs) emitFace(b, points(poly), dir, material, bx, by, bz);
                }
            }
            if (split && hasPos != hasNeg) {
                List<Vector3> section = new ArrayList<>(cut.section(c)); // counter-clockwise about +n
                if (hasPos) java.util.Collections.reverse(section);   // the positive half's cap faces -n
                emitCut(b, section, SurfaceIds.cut(cutSerial, material), e1, e2);
            }
        }
        return b.build();
    }

    /** The face's corners, counter-clockwise from outside, with the plane's crossing points inserted. */
    private static List<PolyVertex> facePolygon(StructureCut cut, int cell, int dir) {
        StructureGrid g = cut.grid();
        int i = g.cellI(cell), j = g.cellJ(cell), k = g.cellK(cell);
        int[][] corners = StructureCut.FACE_CORNERS[dir];
        List<PolyVertex> out = new ArrayList<>(6);
        for (int m = 0; m < 4; m++) {
            int[] a = corners[m], bb = corners[(m + 1) % 4];
            int ai = i + a[0], aj = j + a[1], ak = k + a[2];
            int bi = i + bb[0], bj = j + bb[1], bk = k + bb[2];
            double da = cut.d(ai, aj, ak), db = cut.d(bi, bj, bk);
            out.add(new PolyVertex(new Vector3(g.x(ai), g.y(aj), g.z(ak)), da));
            if ((da > 0 && db < 0) || (da < 0 && db > 0)) {
                int axis = ai != bi ? 0 : aj != bj ? 1 : 2;
                out.add(new PolyVertex(cut.crossing(Math.min(ai, bi), Math.min(aj, bj), Math.min(ak, bk), axis), 0));
            }
        }
        return out;
    }

    /** The part of a crossed face on {@code side} of the plane (contiguous, since faces are convex). */
    private static List<Vector3> portion(List<PolyVertex> poly, int side) {
        int size = poly.size();
        int start = -1;
        for (int m = 0; m < size; m++) {
            boolean here = poly.get(m).d * side > 0, before = poly.get((m + size - 1) % size).d * side > 0;
            if (here && !before) { start = (m + size - 1) % size; break; } // begin at the zero vertex before the run
        }
        List<Vector3> out = new ArrayList<>(size);
        for (int m = 0; m < size; m++) {
            PolyVertex v = poly.get((start + m) % size);
            if (m > 0 && v.d * side < 0) break;
            out.add(v.p);
            if (m > 0 && v.d == 0) break;
        }
        return out;
    }

    private static List<Vector3> points(List<PolyVertex> poly) {
        List<Vector3> out = new ArrayList<>(poly.size());
        for (PolyVertex v : poly) out.add(v.p);
        return out;
    }

    private static void emitFace(TriMeshBuilder b, List<Vector3> poly, int dir, int material, int bx, int by, int bz) {
        int surface = SurfaceIds.face(dir, material);
        int[] idx = new int[poly.size()];
        float[] uv = new float[poly.size() * 2];
        for (int m = 0; m < poly.size(); m++) {
            Vector3 p = poly.get(m);
            idx[m] = b.addVertex(p.x(), p.y(), p.z());
            double lx = p.x() - bx, ly = p.y() - by, lz = p.z() - bz;
            double u, v;
            switch (dir) {
                case SurfaceIds.DOWN -> { u = lx; v = 1 - lz; }
                case SurfaceIds.UP -> { u = lx; v = lz; }
                case SurfaceIds.NORTH -> { u = 1 - lx; v = 1 - ly; }
                case SurfaceIds.SOUTH -> { u = lx; v = 1 - ly; }
                case SurfaceIds.WEST -> { u = lz; v = 1 - ly; }
                default -> { u = 1 - lz; v = 1 - ly; }
            }
            uv[m * 2] = (float) u;
            uv[m * 2 + 1] = (float) v;
        }
        fan(b, idx, uv, surface);
    }

    private static void emitCut(TriMeshBuilder b, List<Vector3> poly, int surface, Vector3 e1, Vector3 e2) {
        if (poly.size() < 3) return;
        int[] idx = new int[poly.size()];
        float[] uv = new float[poly.size() * 2];
        for (int m = 0; m < poly.size(); m++) {
            Vector3 p = poly.get(m);
            idx[m] = b.addVertex(p.x(), p.y(), p.z());
            // Planar mapping continuous across cells; the cut texture repeats.
            uv[m * 2] = (float) p.dot(e1);
            uv[m * 2 + 1] = (float) p.dot(e2);
        }
        fan(b, idx, uv, surface);
    }

    /** Fan triangulation; valid because every polygon emitted is strictly convex. */
    private static void fan(TriMeshBuilder b, int[] idx, float[] uv, int surface) {
        for (int m = 1; m + 1 < idx.length; m++) {
            b.addTriangle(idx[0], idx[m], idx[m + 1], uv[0], uv[1], uv[m * 2], uv[m * 2 + 1], uv[(m + 1) * 2], uv[(m + 1) * 2 + 1], surface);
        }
    }
}
