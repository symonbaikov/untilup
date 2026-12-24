import CoreGraphics
import Foundation
import Metal
import RealityKit

/// The room a medal is photographed in: dark, with a few soft lamps. Metal shows nothing but the room.
@MainActor enum Studio {
    static func light() throws -> EnvironmentResource {
        let w = 1024, h = 512
        var px = [Float](repeating: 1, count: w * h * 4)
        struct Lamp { let lon, lat, w, h, soft: Float; let color: SIMD3<Float> }
        // Degrees. 0 is behind the camera, where the front of the medal looks.
        let lamps = [
            // Wide and weak: it lifts the flat field out of the dark, brighter on one side.
            Lamp(lon: -28, lat: 14, w: 22, h: 14, soft: 60, color: [0.95, 0.94, 0.92]),
            Lamp(lon: -42, lat: 38, w: 34, h: 22, soft: 12, color: [7, 6.9, 6.6]),
            Lamp(lon: 58, lat: 8, w: 9, h: 48, soft: 7, color: [5, 5, 5.2]),
            Lamp(lon: -88, lat: 0, w: 8, h: 55, soft: 8, color: [5, 5.1, 5.4]),
            Lamp(lon: 10, lat: 76, w: 60, h: 10, soft: 14, color: [4, 4, 4]),
            Lamp(lon: 8, lat: -48, w: 40, h: 8, soft: 14, color: [1.6, 1.4, 1.2]),
            Lamp(lon: 150, lat: 25, w: 40, h: 30, soft: 15, color: [4, 4, 4.2]),
        ]
        for y in 0..<h {
            let lat = 90 - (Float(y) + 0.5) / Float(h) * 180
            for x in 0..<w {
                let lon = (Float(x) + 0.5) / Float(w) * 360 - 180
                var c = SIMD3<Float>(0.34, 0.34, 0.36) + SIMD3(repeating: 0.32) * (lat / 90)
                for lamp in lamps {
                    var dx = abs(lon - lamp.lon)
                    if dx > 180 { dx = 360 - dx }
                    let a = 1 - Relief.smooth((dx - lamp.w) / lamp.soft + 0.5)
                    let b = 1 - Relief.smooth((abs(lat - lamp.lat) - lamp.h) / lamp.soft + 0.5)
                    c += lamp.color * a * b
                }
                let i = (y * w + x) * 4
                px[i] = c.x
                px[i + 1] = c.y
                px[i + 2] = c.z
            }
        }
        let image = CGImage(
            width: w, height: h, bitsPerComponent: 32, bitsPerPixel: 128, bytesPerRow: w * 16,
            space: CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
            provider: CGDataProvider(data: px.withUnsafeBytes { Data($0) } as CFData)!, decode: nil, shouldInterpolate: true,
            intent: .defaultIntent)!
        return try EnvironmentResource(equirectangular: image, withName: "studio")
    }
}

/// A medal and its room, drawn into a texture: for the still pictures and for the one that turns.
@MainActor public final class Stage {
    /// How a medal rests, a little to the side: head on it would look flat.
    public nonisolated static let yaw: Float = -0.3
    public nonisolated static let pitch: Float = -0.12

    public let device: any MTLDevice
    private let renderer: RealityRenderer
    private let turning = Entity()

    public init() throws {
        device = MTLCreateSystemDefaultDevice()!
        renderer = try RealityRenderer()
        renderer.lighting.resource = try Studio.light()
        renderer.cameraSettings.colorBackground = .color(CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 0))
        renderer.cameraSettings.antialiasing = .multisample4X
        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = 20
        camera.position = [0, 0, 6.4]
        renderer.entities.append(camera)
        renderer.activeCamera = camera
        renderer.entities.append(turning)
    }

    public func show(_ medal: MedalModel) {
        turning.children.removeAll()
        turning.addChild(medal.entity)
    }

    /// Radians: `yaw` around the upright, `pitch` towards the eye.
    public func turn(yaw: Float, pitch: Float) {
        turning.orientation = simd_quatf(angle: pitch, axis: [1, 0, 0]) * simd_quatf(angle: yaw, axis: [0, 1, 0])
    }

    public func draw(
        into texture: any MTLTexture, whenScheduled: (@Sendable () -> Void)? = nil,
        then actions: [RealityRenderer.MetalEventAction] = []
    ) throws {
        let output = try RealityRenderer.CameraOutput(.singleProjection(colorTexture: texture))
        try renderer.updateAndRender(
            deltaTime: 0, cameraOutput: output, whenScheduled: { _ in whenScheduled?() }, actionsAfterRender: actions)
    }

    public func picture(_ side: Int) async throws -> CGImage {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm_srgb, width: side, height: side, mipmapped: false)
        d.usage = [.renderTarget, .shaderRead]
        d.storageMode = .shared
        let texture = device.makeTexture(descriptor: d)!
        // The renderer's own "complete" comes before the picture is there. The chip knows when it is.
        let ready = device.makeSharedEvent()!
        try draw(into: texture, then: [.signal(ready, value: 1)])
        let listener = MTLSharedEventListener()
        await withCheckedContinuation { done in
            ready.notify(listener, atValue: 1) { _, _ in done.resume() }
        }
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        texture.getBytes(&bytes, bytesPerRow: side * 4, from: MTLRegionMake2D(0, 0, side, side), mipmapLevel: 0)
        return CGImage(
            width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: side * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
            provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
    }
}
