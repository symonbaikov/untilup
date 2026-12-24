import CoreGraphics
import Foundation

/// Square pictures of one side of a medal, from -1 to 1 both ways, the first row on top.
struct Grid {
    let n: Int
    var v: [Float]

    init(_ n: Int, _ value: Float = 0) {
        self.n = n
        v = [Float](repeating: value, count: n * n)
    }

    /// Between the pixels, for the mesh. `x` and `y` from -1 to 1, y up.
    func at(_ x: Float, _ y: Float) -> Float {
        let fx = min(max((x + 1) / 2 * Float(n) - 0.5, 0), Float(n) - 1.001)
        let fy = min(max((1 - y) / 2 * Float(n) - 0.5, 0), Float(n) - 1.001)
        let i = Int(fx), j = Int(fy), a = fx - Float(i), b = fy - Float(j)
        let k = j * n + i
        return (v[k] * (1 - a) + v[k + 1] * a) * (1 - b) + (v[k + n] * (1 - a) + v[k + n + 1] * a) * b
    }

    /// Three box blurs, close to a Gaussian. `r` in pixels.
    func blurred(_ r: Int, times: Int = 3) -> Grid {
        guard r > 0 else { return self }
        var a = self, b = self
        let w = 1 / Float(2 * r + 1)
        for _ in 0..<times {
            a.v.withUnsafeMutableBufferPointer { a in
                b.v.withUnsafeMutableBufferPointer { b in
                    for (from, to) in [(a, b), (b, a)] {
                        // Each pass blurs rows and turns the picture, so two of them do both ways.
                        for y in 0..<n {
                            let row = y * n
                            var sum = from[row] * Float(r + 1)
                            for x in 0..<r { sum += from[row + min(x, n - 1)] }
                            for x in 0..<n {
                                sum += from[row + min(x + r, n - 1)]
                                to[x * n + y] = sum * w
                                sum -= from[row + max(x - r, 0)]
                            }
                        }
                    }
                }
            }
        }
        return a
    }
}

/// One step of the relief: a shape that stands out of the field, or is cut into it. Its path is never changed after it is made.
struct Layer: @unchecked Sendable {
    enum Edge {
        /// Flat on top, with a rounded edge this wide.
        case round(Float)
        /// Rises to a ridge in the middle, like a chisel's work, and is cut off this far from the edge.
        case ridge(Float)
    }

    let path: CGPath
    /// Below zero it is cut in.
    var rise: Float = 0.075
    var edge: Edge = .round(0.03)
}

enum Raster {
    /// How deep inside the path each pixel lies, 0 outside. Drawn at twice the size for soft stairs.
    static func depth(_ path: CGPath, _ n: Int) -> Grid {
        let big = n * 2
        var mask = [UInt8](repeating: 0, count: big * big)
        mask.withUnsafeMutableBytes { bytes in
            let c = CGContext(
                data: bytes.baseAddress, width: big, height: big, bitsPerComponent: 8, bytesPerRow: big,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
            c.translateBy(x: CGFloat(big) / 2, y: CGFloat(big) / 2)
            c.scaleBy(x: CGFloat(big) / 2, y: CGFloat(big) / 2)
            c.setFillColor(gray: 1, alpha: 1)
            c.addPath(path)
            c.fillPath()
        }
        var d = [Float](repeating: 0, count: big * big)
        let far: Float = 1e9
        for i in d.indices { d[i] = mask[i] > 127 ? far : 0 }
        nearest(&d, big)
        nearest(&d, big)
        var out = Grid(n)
        let unit = 2 / Float(big)
        for y in 0..<n {
            for x in 0..<n {
                let k = y * 2 * big + x * 2
                let sum = d[k].squareRoot() + d[k + 1].squareRoot() + d[k + big].squareRoot() + d[k + big + 1].squareRoot()
                out.v[y * n + x] = min(sum / 4 * unit, 2)
            }
        }
        return out
    }

    /// Felzenszwalb and Huttenlocher's squared distance along the rows, and turns the picture.
    private static func nearest(_ d: inout [Float], _ n: Int) {
        var out = [Float](repeating: 0, count: n * n)
        var place = [Int](repeating: 0, count: n), border = [Float](repeating: 0, count: n + 1)
        d.withUnsafeBufferPointer { d in
            out.withUnsafeMutableBufferPointer { out in
                place.withUnsafeMutableBufferPointer { v in
                    border.withUnsafeMutableBufferPointer { z in
                        for y in 0..<n {
                            let f = d.baseAddress! + y * n
                            var k = 0
                            v[0] = 0
                            z[0] = -.infinity
                            z[1] = .infinity
                            for q in 1..<n {
                                let fq = f[q] + Float(q * q)
                                var s = (fq - f[v[k]] - Float(v[k] * v[k])) / Float(2 * (q - v[k]))
                                while s <= z[k] {
                                    k -= 1
                                    s = (fq - f[v[k]] - Float(v[k] * v[k])) / Float(2 * (q - v[k]))
                                }
                                k += 1
                                v[k] = q
                                z[k] = s
                                z[k + 1] = .infinity
                            }
                            k = 0
                            for q in 0..<n {
                                while z[k + 1] < Float(q) { k += 1 }
                                let far = q - v[k]
                                out[q * n + y] = Float(far * far) + f[v[k]]
                            }
                        }
                    }
                }
            }
        }
        d = out
    }
}

/// Height, colour and polish of one side.
struct Relief {
    static let rim: Float = 0.1
    let height: Grid
    let normal: CGImage
    let color: CGImage
    let roughness: CGImage
    let metallic: CGImage

    /// `enamel` fills the field between the rim and the mark. `seed` makes the grain of each side its own.
    init(outline: CGPath, layers: [Layer], metal: SIMD3<Float>, enamel: SIMD3<Float>?, n: Int) {
        let depth = Raster.depth(outline, n)
        let count = n * n
        var h = Grid(n), mark = Grid(n), field = Grid(n)
        for i in 0..<count {
            let d = depth.v[i]
            guard d > 0 else { continue }
            // The rim: round outside, flat on top, and a short slope down to the field.
            let up = Self.round(d / 0.045), down = Self.smooth((d - Self.rim) / 0.03)
            // The field swells a little, so the light runs over it when the medal turns.
            let x = (Float(i % n) + 0.5) / Float(n) * 2 - 1, y = 1 - (Float(i / n) + 0.5) / Float(n) * 2
            field.v[i] = 0.012 + 0.055 * (1 - x * x - y * y)
            h.v[i] = 0.085 * up * (1 - down) + field.v[i] * down
            mark.v[i] = 1 - down
        }
        for layer in layers {
            let inside = Raster.depth(layer.path, n)
            for i in 0..<count where inside.v[i] > 0 && depth.v[i] > Self.rim {
                let d = inside.v[i]
                let shape: Float
                switch layer.edge {
                case .round(let width): shape = Self.round(d / width)
                case .ridge(let width): shape = 0.25 * Self.round(d / 0.015) + 0.75 * min(d / width, 1)
                }
                if layer.rise > 0 {
                    h.v[i] = max(h.v[i], field.v[i] + layer.rise * shape)
                    mark.v[i] = max(mark.v[i], min(d / 0.008, 1))
                } else {
                    // Not on the slope up to the rim.
                    h.v[i] += layer.rise * shape * Self.smooth((depth.v[i] - Self.rim - 0.03) / 0.03)
                }
            }
        }
        h = h.blurred(1, times: 2)
        height = h

        // Hollows are darker: less light gets there, and that is where metal goes dull.
        let around = h.blurred(n / 64)
        var normals = [UInt8](repeating: 255, count: count * 4), colors = normals
        var rough = [UInt8](repeating: 0, count: count), metals = rough
        let step = 4 / Float(n)
        var noise = SystemNoise()
        for y in 0..<n {
            for x in 0..<n {
                let i = y * n + x
                let l = h.v[y * n + max(x - 1, 0)], r = h.v[y * n + min(x + 1, n - 1)]
                let t = h.v[max(y - 1, 0) * n + x], b = h.v[min(y + 1, n - 1) * n + x]
                let polish = mark.v[i], field = 1 - polish
                let glaze = enamel == nil ? 0 : field
                // The field is blasted with sand, the mark and the rim are polished.
                let grain = 0.09 * (field - glaze)
                var nx = (l - r) / step + grain * noise.next(), ny = (b - t) / step + grain * noise.next()
                let nz = 1 / (nx * nx + ny * ny + 1).squareRoot()
                nx *= nz
                ny *= nz
                normals[i * 4] = Self.byte(nx / 2 + 0.5)
                normals[i * 4 + 1] = Self.byte(ny / 2 + 0.5)
                normals[i * 4 + 2] = Self.byte(nz / 2 + 0.5)
                let hollow = min(max((around.v[i] - h.v[i]) * 14, 0), 1)
                let worn = metal * (1 - 0.55 * hollow) * (1 - 0.3 * (field - glaze))
                let c = worn * (1 - glaze) + (enamel ?? .zero) * (1 - 0.35 * hollow) * glaze
                for k in 0..<3 { colors[i * 4 + k] = Self.byte(c[k]) }
                rough[i] = Self.byte(0.2 * polish + 0.42 * (field - glaze) + 0.12 * glaze + 0.25 * hollow * (1 - glaze))
                metals[i] = Self.byte(1 - glaze)
            }
        }
        normal = Self.picture(normals, n, CGColorSpace(name: CGColorSpace.linearSRGB)!)
        color = Self.picture(colors, n, CGColorSpace(name: CGColorSpace.sRGB)!)
        roughness = Self.gray(rough, n)
        metallic = Self.gray(metals, n)
    }

    static func round(_ t: Float) -> Float {
        let t = min(max(t, 0), 1)
        return (1 - (1 - t) * (1 - t)).squareRoot()
    }

    static func smooth(_ t: Float) -> Float {
        let t = min(max(t, 0), 1)
        return t * t * (3 - 2 * t)
    }

    static func byte(_ x: Float) -> UInt8 { UInt8(min(max(x, 0), 1) * 255 + 0.5) }

    static func picture(_ bytes: [UInt8], _ n: Int, _ space: CGColorSpace) -> CGImage {
        CGImage(
            width: n, height: bytes.count / n / 4, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: n * 4, space: space,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
    }

    static func gray(_ bytes: [UInt8], _ n: Int) -> CGImage {
        CGImage(
            width: n, height: bytes.count / n, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: n,
            space: CGColorSpace(name: CGColorSpace.linearGray)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
            provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
    }
}

/// The same grain every time, so two pictures of a medal are equal.
struct SystemNoise {
    private var state: UInt64 = 0x9E37_79B9_7F4A_7C15
    /// From -1 to 1.
    mutating func next() -> Float {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return Float(state >> 40) / Float(1 << 23) - 1
    }
}
