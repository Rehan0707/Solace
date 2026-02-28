//
//  Haptics.swift
//  Solace
//
//  Centralized haptic feedback utility
//  Uses Apple system haptics (subtle, calm, SSC‑friendly)
//

/// Haptics are used sparingly to reinforce calm, intentional moments
/// (e.g., session lock, completion), not for constant feedback.

import UIKit

enum Haptics {

    // MARK: - Notification Feedback

    static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
    }

    static func warning() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.warning)
    }

    static func error() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.error)
    }

    // MARK: - Impact Feedback
    
    static func light() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
    }

    static func medium() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
    }
    
    static func rigid() {
        let generator = UIImpactFeedbackGenerator(style: .rigid)
        generator.prepare()
        generator.impactOccurred()
    }

    static func soft() {
        let generator = UIImpactFeedbackGenerator(style: .soft)
        generator.prepare()
        generator.impactOccurred()
    }

    // MARK: - Selection Feedback

    static func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }
    
    // MARK: - Specialized
    
    static func playTone() {
        // This is a placeholder for a high-end audio/haptic sync
        soft()
    }

    /// Specialized haptic for rhythmic breathing
    static func rhythmicBreath(inhale: Bool) {
        let generator = UIImpactFeedbackGenerator(style: inhale ? .medium : .soft)
        generator.prepare()
        generator.impactOccurred(intensity: inhale ? 0.8 : 0.4)
    }

    /// High-end celebration haptic for goal achievement
    static func successCelebration() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
        
        // Followed by a small series of "sparks"
        for i in 1...3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.15) {
                let impact = UIImpactFeedbackGenerator(style: .light)
                impact.prepare()
                impact.impactOccurred(intensity: 0.5 / Double(i))
            }
        }
    }

    /// Custom haptic pattern for water/fluid interaction
    static func fluidSip() {
        // A soft landing followed by a subtle medium pulse to feel like a drop
        let soft = UIImpactFeedbackGenerator(style: .soft)
        let medium = UIImpactFeedbackGenerator(style: .medium)
        
        soft.prepare()
        medium.prepare()
        
        soft.impactOccurred()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            medium.impactOccurred(intensity: 0.7)
        }
    }
}
