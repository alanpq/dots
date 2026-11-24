pragma Singleton
import Quickshell
import QtQuick

// Colors and fonts live in the generated Theme singleton.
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

    readonly property int calTitleMaxWidth: 160
    readonly property int calPopupPad: 12
    readonly property int calAgendaSpacing: 6
    readonly property int calAgendaColGap: 12
    readonly property int calTimeWidth: 56
    readonly property int calAgendaTitleMaxWidth: 280
    readonly property int calNowPadH: 6
    readonly property int calNowPadV: 3
    readonly property real calNowTintAlpha: 0.18
    readonly property int calListWidth: 300
    readonly property int calRowHPad: 12
    readonly property int calRowVPad: 5
    readonly property int calDetailWidth: 340
    readonly property int calDetailSpacing: 8
    readonly property int calDetailGlyphW: 18
    readonly property int calDetailRowGap: 8
    readonly property int calDetailDescMaxLines: 10
    readonly property int calSlideDuration: 180
    readonly property int calDetailBtnPadY: 5
    readonly property int calDetailBtnSpacing: 2

    readonly property int notifyWidth: 360
    readonly property int notifyPad: 10
    readonly property int notifyTimeout: 5000

    readonly property int popupBorderWidth: 1

    readonly property int menuMinWidth: 180
    readonly property int menuRowHPad: 12
    readonly property int menuRowVPad: 6
    readonly property int menuRowSpacing: 8
    readonly property int menuSeparatorMargin: 4
    readonly property int menuIconSize: 16
    readonly property int menuIndent: 14

    readonly property int volPopupPad: 10
    readonly property int volSliderSpacing: 10
    readonly property int volRowSpacing: 10
    readonly property int volIconWidth: 20
    readonly property int volSliderWidth: 150
    readonly property int volSliderHeight: 4
    readonly property int volKnobSize: 12
    readonly property int volPctWidth: 44

    // Match the selector width to a slider row.
    readonly property int volRowWidth: volIconWidth + 2 * volRowSpacing + volSliderWidth + volPctWidth
    readonly property int volSelectorSpacing: 8
    readonly property int volSelectorRowVPad: 6

    readonly property int lockClockSize: 86
    readonly property int lockInputWidth: 280
    readonly property int lockInputPad: 4
    readonly property int lockDotSpacing: 4
    readonly property int lockStatusTimeout: 3000
    readonly property int lockStatusFadeDuration: 180
    readonly property int lockStatusShift: 6
    readonly property int lockShakeDistance: 8
    readonly property int lockShakeStepDuration: 40
    readonly property int lockFadeDuration: 300
    readonly property int lockContentShift: 16
    readonly property int lockCaptureTimeout: 500
    readonly property int lockDotFadeDuration: 150
    // Percent: dots grow from / shrink to this size.
    readonly property int lockDotScale: 60
}
