import SwiftUI

#if os(macOS)
import AppKit
#else
import UIKit
#endif

extension Color {
    /// Cross-platform control background color (e.g. for cards and text fields).
    /// Uses NSColor.controlBackgroundColor on macOS and UIColor.secondarySystemBackground on iOS.
    static var platformControlBackground: Color {
        #if os(macOS)
        return Color(NSColor.controlBackgroundColor)
        #else
        return Color(UIColor.secondarySystemBackground)
        #endif
    }
    
    /// Cross-platform window background color.
    /// Uses NSColor.windowBackgroundColor on macOS and UIColor.systemBackground on iOS.
    static var platformWindowBackground: Color {
        #if os(macOS)
        return Color(NSColor.windowBackgroundColor)
        #else
        return Color(UIColor.systemBackground)
        #endif
    }
}
