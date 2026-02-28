import SwiftUI

struct MeshBackground: View {
    var body: some View {
        if #available(iOS 18.0, *) {
            MeshGradient(
                width: 3,
                height: 3,
                points: [
                    [0, 0], [0.5, 0], [1, 0],
                    [0, 0.5], [0.5, 0.5], [1, 0.5],
                    [0, 1], [0.5, 1], [1, 1]
                ],
                colors: [
                    Color(red: 1.00, green: 0.94, blue: 0.84), // Top Left: Soft Honey
                    Color(red: 1.00, green: 0.98, blue: 0.92), // Top Mid: Cream
                    Color(red: 1.00, green: 0.92, blue: 0.80), // Top Right: Light Amber
                    
                    Color(red: 1.00, green: 0.96, blue: 0.88), // Mid Left: Warm Ivory
                    Color(red: 1.00, green: 1.00, blue: 1.00), // Mid Mid: Pure Light
                    Color(red: 1.00, green: 0.94, blue: 0.82), // Mid Right: Soft Sunbrush
                    
                    Color(red: 1.00, green: 0.98, blue: 0.94), // Bottom Left: Pearl
                    Color(red: 1.00, green: 0.96, blue: 0.90), // Bottom Mid: Linen
                    Color(red: 1.00, green: 0.92, blue: 0.86)  // Bottom Right: Shell
                ]
            )
            .ignoresSafeArea()
        } else {
            LinearGradient(
                colors: [
                    Color(red: 1.00, green: 0.92, blue: 0.82),
                    Color(red: 1.00, green: 0.96, blue: 0.88),
                    Color(red: 1.00, green: 0.98, blue: 0.95)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        }
    }
}

