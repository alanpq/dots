pragma Singleton
import Quickshell
import QtQuick

// Static design tokens: spacing, sizes, radii, and animation timings.
// Colors and fonts live in the stylix-generated Theme singleton.
Singleton {
    readonly property int barHeight: 34
    readonly property int gap: 6

    readonly property int sectionHPad: 10
    readonly property int sectionRadius: 0
    readonly property int sectionSpacing: 6

    readonly property int trayIconSize: 20
    readonly property int traySlotGap: 6
    readonly property int trayExpandDuration: 180
    readonly property int trayToggleFontBump: 5

    readonly property int mediaMaxWidth: 320
}
