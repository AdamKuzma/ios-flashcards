//
//  NoiseOverlay.swift
//  Flashcards
//

import SwiftUI

struct NoiseOverlay: View {
    let grainSize: CGFloat
    let density: CGFloat
    let blackOpacity: CGFloat
    let whiteOpacity: CGFloat
    
    // Fixed size for the noise texture - large enough to cover any card
    private let textureSize = CGSize(width: 400, height: 600)
    
    init(
        grainSize: CGFloat = 2.5,
        density: CGFloat = 0.05,
        blackOpacity: CGFloat = 0.20,
        whiteOpacity: CGFloat = 0.25
    ) {
        self.grainSize = grainSize
        self.density = density
        self.blackOpacity = blackOpacity
        self.whiteOpacity = whiteOpacity
    }
    
    var body: some View {
        // Render at fixed size, clipped to parent bounds
        Canvas { context, _ in
            let columns = Int(textureSize.width / grainSize)
            let rows = Int(textureSize.height / grainSize)
            
            // Use a seeded random for consistent noise pattern
            var rng = SeededRandomNumberGenerator(seed: 42)
            
            for row in 0..<rows {
                for col in 0..<columns {
                    // Only draw based on density
                    guard Double.random(in: 0...1, using: &rng) < density else { continue }
                    
                    let x = CGFloat(col) * grainSize
                    let y = CGFloat(row) * grainSize
                    
                    // Vary the grain size for organic feel
                    let sizeVariation = CGFloat.random(in: 0.5...2.0, using: &rng)
                    let actualSize = grainSize * sizeVariation
                    
                    // Randomly choose black or white grain with varying opacity
                    let isBlack = Bool.random(using: &rng)
                    let opacityVariation = CGFloat.random(in: 0.3...1.0, using: &rng)
                    
                    let color: Color = isBlack
                        ? Color.black.opacity(blackOpacity * opacityVariation)
                        : Color.white.opacity(whiteOpacity * opacityVariation)
                    
                    // Create organic blob shape
                    let blobPath = createBlobPath(
                        center: CGPoint(x: x, y: y),
                        size: actualSize,
                        rng: &rng
                    )
                    
                    context.fill(blobPath, with: .color(color))
                }
            }
        }
        .frame(width: textureSize.width, height: textureSize.height)
        .drawingGroup() // Rasterize to bitmap so it doesn't re-render during animation
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .allowsHitTesting(false)
    }
    
    // Creates an organic, paint-splash-like blob shape
    private func createBlobPath(center: CGPoint, size: CGFloat, rng: inout SeededRandomNumberGenerator) -> Path {
        var path = Path()
        
        // Number of points around the blob (more = smoother but more complex)
        let pointCount = Int.random(in: 5...8, using: &rng)
        let angleStep = (2 * CGFloat.pi) / CGFloat(pointCount)
        
        var points: [CGPoint] = []
        
        // Generate irregular points around center
        for i in 0..<pointCount {
            let angle = angleStep * CGFloat(i)
            // Vary the radius for each point to create irregular shape
            let radiusVariation = CGFloat.random(in: 1.0...1.0, using: &rng)
            let radius = (size / 2) * radiusVariation
            
            // Add some angle jitter for more organic feel
            let angleJitter = CGFloat.random(in: -2.0...3.0, using: &rng)
            let finalAngle = angle + angleJitter
            
            let point = CGPoint(
                x: center.x + cos(finalAngle) * radius,
                y: center.y + sin(finalAngle) * radius
            )
            points.append(point)
        }
        
        guard points.count >= 3 else { return path }
        
        // Create smooth blob using quadratic curves
        path.move(to: points[0])
        
        for i in 0..<points.count {
            let current = points[i]
            let next = points[(i + 1) % points.count]
            
            // Midpoint for smooth curve
            let midPoint = CGPoint(
                x: (current.x + next.x) / 2,
                y: (current.y + next.y) / 2
            )
            
            path.addQuadCurve(to: midPoint, control: current)
        }
        
        path.closeSubpath()
        return path
    }
}

// Seeded random number generator for consistent noise
struct SeededRandomNumberGenerator: RandomNumberGenerator {
    var state: UInt64
    
    init(seed: UInt64) {
        state = seed
    }
    
    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}

extension CGFloat {
    static func random(in range: ClosedRange<CGFloat>, using generator: inout some RandomNumberGenerator) -> CGFloat {
        CGFloat(Double.random(in: Double(range.lowerBound)...Double(range.upperBound), using: &generator))
    }
}

extension View {
    func noiseOverlay(
        grainSize: CGFloat = 3.5,
        density: CGFloat = 0.075,
        blackOpacity: CGFloat = 0.20,
        whiteOpacity: CGFloat = 0.25
    ) -> some View {
        self.overlay {
            NoiseOverlay(
                grainSize: grainSize,
                density: density,
                blackOpacity: blackOpacity,
                whiteOpacity: whiteOpacity
            )
        }
    }
}

#Preview {
    Color(red: 47/255, green: 86/255, blue: 237/255)
        .frame(width: 200, height: 300)
        .noiseOverlay()
        .clipShape(RoundedRectangle(cornerRadius: 24))
}
