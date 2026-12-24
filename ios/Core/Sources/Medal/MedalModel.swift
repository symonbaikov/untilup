import CoreGraphics
import RealityKit

/// The mesh of a medal, struck on both sides.
@MainActor public struct MedalModel {
    let entity: Entity
    private static let thickness: Float = 0.17

    /// The slow part: may run anywhere.
    public struct Parts: Sendable {
        let front, back: Relief
        let radius: [Float]
        let edge: CGImage
        let metal: SIMD3<Float>

        nonisolated init(outline: CGPath, front: [Layer], back: [Layer], metal: SIMD3<Float>, enamel: SIMD3<Float>?, n: Int = 1024) {
            self.metal = metal
            self.front = Relief(outline: outline, layers: front, metal: metal, enamel: enamel, n: n)
            self.back = Relief(outline: outline, layers: back, metal: metal, enamel: nil, n: n)
            radius = Self.radius(outline, 720)
            // Fine upright grooves around the edge, as on a coin.
            var bytes: [UInt8] = []
            for _ in 0..<8 {
                for x in 0..<32 {
                    let a = Float(x) / 32 * 2 * .pi
                    let nx = 0.75 * sin(a), nz = (1 - nx * nx).squareRoot()
                    bytes += [Relief.byte(nx / 2 + 0.5), 128, Relief.byte(nz / 2 + 0.5), 255]
                }
            }
            edge = Relief.picture(bytes, 32, CGColorSpace(name: CGColorSpace.linearSRGB)!)
        }

        /// How far the outline is from the middle in every direction. It must be seen whole from there.
        nonisolated private static func radius(_ path: CGPath, _ count: Int) -> [Float] {
            var points: [CGPoint] = []
            path.flattened(threshold: 0.0005).applyWithBlock { e in
                if e.pointee.type != .closeSubpath { points.append(e.pointee.points[0]) }
            }
            return (0..<count).map { i in
                let a = Double(i) / Double(count) * 2 * .pi, dx = cos(a), dy = sin(a)
                var best = 0.0
                for (p, q) in zip(points, points.dropFirst() + points.prefix(1)) {
                    let ex = q.x - p.x, ey = q.y - p.y, det = ex * dy - ey * dx
                    guard abs(det) > 1e-12 else { continue }
                    let t = (ex * p.y - ey * p.x) / det, s = (dx * p.y - dy * p.x) / det
                    if t > 0, s >= -1e-9, s <= 1 + 1e-9 { best = max(best, t) }
                }
                return Float(best)
            }
        }
    }

    public init(_ parts: Parts) throws {
        let half = Self.thickness / 2, around = parts.radius.count, rings = 128
        func side(_ relief: Relief, _ flip: Float) -> MeshDescriptor {
            var d = MeshDescriptor(), at: [SIMD3<Float>] = [], uv: [SIMD2<Float>] = [], index: [UInt32] = []
            for ring in 0...rings {
                let s = Float(ring) / Float(rings)
                for i in 0..<around {
                    let a = Float(i) / Float(around) * 2 * .pi, r = parts.radius[i] * s
                    let x = r * cos(a), y = r * sin(a)
                    at.append([x * flip, y, (half + relief.height.at(x, y) * (ring == rings ? 0 : 1)) * flip])
                    uv.append([(x + 1) / 2, (y + 1) / 2])
                    guard ring > 0 else { continue }
                    let j = (i + 1) % around, out = ring * around, inner = out - around
                    index += [inner + i, out + i, out + j, inner + i, out + j, inner + j].map(UInt32.init)
                }
            }
            d.positions = MeshBuffer(at)
            d.textureCoordinates = MeshBuffer(uv)
            // Flat ones: the picture of normals already holds the whole relief.
            d.normals = MeshBuffer([SIMD3<Float>](repeating: [0, 0, flip], count: at.count))
            d.tangents = MeshBuffer([SIMD3<Float>](repeating: [flip, 0, 0], count: at.count))
            d.bitangents = MeshBuffer([SIMD3<Float>](repeating: [0, 1, 0], count: at.count))
            d.primitives = .triangles(index)
            return d
        }
        func wall() -> MeshDescriptor {
            var d = MeshDescriptor(), at: [SIMD3<Float>] = [], uv: [SIMD2<Float>] = [], index: [UInt32] = []
            var out: [SIMD3<Float>] = [], along: [SIMD3<Float>] = []
            let points = (0...around).map { i in
                let a = Float(i) / Float(around) * 2 * .pi, r = parts.radius[i % around]
                return SIMD3<Float>(r * cos(a), r * sin(a), 0)
            }
            var length: Float = 0
            let whole = zip(points, points.dropFirst()).reduce(Float(0)) { $0 + simd_distance($1.0, $1.1) }
            let grooves = (whole / 0.035).rounded()
            for i in 0...around {
                if i > 0 { length += simd_distance(points[i], points[i - 1]) }
                let t = simd_normalize(points[(i + 1) % around] - points[(i + around - 1) % around])
                for z in [half, -half] {
                    at.append(points[i] + [0, 0, z])
                    uv.append([length / whole * grooves, z > 0 ? 1 : 0])
                    out.append([t.y, -t.x, 0])
                    along.append(t)
                }
                guard i > 0 else { continue }
                let k = UInt32(i * 2)
                index += [k - 2, k - 1, k + 1, k - 2, k + 1, k]
            }
            d.positions = MeshBuffer(at)
            d.textureCoordinates = MeshBuffer(uv)
            d.normals = MeshBuffer(out)
            d.tangents = MeshBuffer(along)
            d.bitangents = MeshBuffer([SIMD3<Float>](repeating: [0, 0, 1], count: at.count))
            d.primitives = .triangles(index)
            return d
        }
        entity = Entity()
        for (mesh, relief) in [(side(parts.front, 1), parts.front), (side(parts.back, -1), parts.back)] {
            var m = PhysicallyBasedMaterial()
            m.baseColor = .init(texture: .init(try Self.texture(relief.color, .color)))
            m.normal = .init(texture: .init(try Self.texture(relief.normal, .normal)))
            m.roughness = .init(scale: 1, texture: .init(try Self.texture(relief.roughness, .raw)))
            m.metallic = .init(scale: 1, texture: .init(try Self.texture(relief.metallic, .raw)))
            entity.addChild(ModelEntity(mesh: try .generate(from: [mesh]), materials: [m]))
        }
        var m = PhysicallyBasedMaterial()
        let c = parts.metal
        m.baseColor = .init(tint: .init(red: CGFloat(c.x), green: CGFloat(c.y), blue: CGFloat(c.z), alpha: 1))
        m.normal = .init(texture: .init(try Self.texture(parts.edge, .normal)))
        m.roughness = 0.3
        m.metallic = 1.0
        entity.addChild(ModelEntity(mesh: try .generate(from: [wall()]), materials: [m]))
    }

    private static func texture(_ image: CGImage, _ semantic: TextureResource.Semantic) throws -> TextureResource {
        try TextureResource(image: image, options: .init(semantic: semantic, compression: .none, mipmapsMode: .allocateAndGenerateAll))
    }
}
