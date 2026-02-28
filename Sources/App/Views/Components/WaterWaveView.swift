import SwiftUI

struct WaterWaveView: View {
    var progress: CGFloat
    var color: Color
    var tilt: Double = 0.0
    
    @State private var waveOffset = Angle(degrees: 0)
    
    var body: some View {
        ZStack {
            // Background Wave
            Wave(offset: waveOffset, percent: progress, tilt: tilt)
                .fill(
                    LinearGradient(
                        colors: [color.opacity(0.2), color.opacity(0.4)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            
            // Middle Wave
            Wave(offset: waveOffset + Angle(degrees: 90), percent: progress, tilt: tilt)
                .fill(
                    LinearGradient(
                        colors: [color.opacity(0.3), color.opacity(0.5)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .offset(y: 4)
            
            // Top Surface Highlight
            Wave(offset: waveOffset + Angle(degrees: 180), percent: progress, tilt: tilt)
                .stroke(Color.white.opacity(0.3), lineWidth: 1.5)
                .offset(y: 2)
                // Removed the expensive mask - it's a major performance hit during animation

            // Rising Bubbles (Using a separate view to avoid re-rendering the whole wave stack)
            ForEach(0..<8, id: \.self) { _ in
                RisingBubble()
            }
        }
        .drawingGroup() // Critical for performance with complex paths
        .onAppear {
            startAnimation()
        }
    }
    
    private func startAnimation() {
        withAnimation(.linear(duration: 2.5).repeatForever(autoreverses: false)) {
            waveOffset = Angle(degrees: 360)
        }
    }
}

private struct RisingBubble: View {
    @State private var position: CGPoint
    @State private var size: CGFloat
    @State private var opacity: Double
    
    init() {
        _position = State(initialValue: CGPoint(
            x: CGFloat.random(in: 40...170),
            y: CGFloat.random(in: 160...220)
        ))
        _size = State(initialValue: CGFloat.random(in: 2...5))
        _opacity = State(initialValue: Double.random(in: 0.2...0.5))
    }
    
    var body: some View {
        Circle()
            .fill(Color.white.opacity(opacity))
            .frame(width: size, height: size)
            .position(position)
            .onAppear {
                let duration = Double.random(in: 4...7)
                let delay = Double.random(in: 0...3)
                
                withAnimation(
                    Animation.linear(duration: duration)
                        .repeatForever(autoreverses: false)
                        .delay(delay)
                ) {
                    position.y = -20
                }
            }
    }
}

private struct Wave: Shape {
    var offset: Angle
    var percent: Double
    var tilt: Double
    
    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(offset.degrees, tilt) }
        set {
            offset = Angle(degrees: newValue.first)
            tilt = newValue.second
        }
    }
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        if rect.width <= 0 || rect.height <= 0 { return path }

        let lowAmplitude: CGFloat = 5
        let highAmplitude: CGFloat = 8
        let wavelength = rect.width
        
        let baseYOffset = CGFloat(1 - percent) * rect.height
        let tiltHeightDelta = rect.width * 0.5 * CGFloat(tan(tilt))
        
        func calculateY(x: CGFloat, startAngle: Double) -> CGFloat {
            let relativeX = x / wavelength
            let sine = sin(relativeX * 2 * .pi + startAngle)
            
            // Ensure there is always a tiny ripple so it doesn't look "stuck"
            let amplitude = (percent > 0.001 && percent < 0.999) 
                ? (percent > 0.5 ? lowAmplitude : highAmplitude) 
                : 1.5
            
            let tiltFactor = (x / rect.width) * 2 - 1
            let localTiltOffset = tiltFactor * tiltHeightDelta
            
            return baseYOffset + sine * amplitude + localTiltOffset
        }
        
        let startAngle = offset.radians
        path.move(to: CGPoint(x: 0, y: calculateY(x: 0, startAngle: startAngle)))
        
        // Use a larger step (by: 4) for smoother performance
        for x in stride(from: 4, to: rect.width + 4, by: 4) {
            path.addLine(to: CGPoint(x: x, y: calculateY(x: min(x, rect.width), startAngle: startAngle)))
        }
        
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.addLine(to: CGPoint(x: 0, y: rect.height))
        path.closeSubpath()
        
        return path
    }
}
