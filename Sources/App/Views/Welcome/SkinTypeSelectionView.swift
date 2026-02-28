import SwiftUI

struct SkinTypeSelectionView: View {
    @Binding var selectedType: Int
    let color: Color
    
    let skinColors: [Color] = [
        Color(hex: "F9EBE2"),
        Color(hex: "F7DDBD"),
        Color(hex: "D9B382"),
        Color(hex: "C28F42"),
        Color(hex: "8C5E35"),
        Color(hex: "3D2619")
    ]
    
    var body: some View {
        VStack(spacing: 30) {
            Text("PERSONALIZED SYNTHESIS")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(.orange)
                .kerning(1.2)
            
            HStack(spacing: 15) {
                ForEach(1...6, id: \.self) { type in
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(skinColors[type-1])
                                .frame(width: 50, height: 50)
                                .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
                            
                            if selectedType == type {
                                Circle()
                                    .stroke(Color.orange, lineWidth: 2)
                                    .frame(width: 60, height: 60)
                            }
                        }
                        .onTapGesture {
                            withAnimation(.spring()) {
                                selectedType = type
                                Haptics.selection()
                            }
                        }
                        
                        Text("\(type)")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(selectedType == type ? .orange : .secondary)
                    }
                }
            }
            .padding(.horizontal)
            
            Text(descriptionForType(selectedType))
                .font(.system(size: 15, weight: .regular, design: .rounded))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .frame(height: 60)
        }
    }
    
    private func descriptionForType(_ type: Int) -> String {
        switch type {
        case 1: return "Very fair skin. High sensitivity to UV, synthesizes Vitamin D very quickly."
        case 2: return "Fair skin. Common in northern climates. Balanced synthesis and protection."
        case 3: return "Medium skin. Tans gradually, moderate protection from UV."
        case 4: return "Olive or light brown skin. Good natural protection, requires more sun for Vitamin D."
        case 5: return "Dark brown skin. Strong UV protection, needs consistent exposure."
        case 6: return "Very dark or black skin. Maximum UV protection, needs longer sunlight sessions."
        default: return ""
        }
    }
}

#Preview {
    SkinTypeSelectionView(selectedType: .constant(2), color: .orange)
        .padding()
        .background(Color.white)
}
