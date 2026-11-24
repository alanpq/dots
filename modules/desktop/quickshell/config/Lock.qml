pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import QtQuick

// Session lock: `quickshell -c config ipc call lock lock`.
Scope {
    id: root

    // Shared by every screen's input so typing on any output feeds the same buffer.
    property string password: ""
    property bool failed: false
    // Last fingerprint failure message; the text is kept while statusShown fades it out.
    property string status: ""
    property bool statusShown: false
    property string pendingStatus: ""
    // Dots drawn in the input; trails password.length on deletes so removed dots can fade out.
    // A ListModel, not an int: changing an int model rebuilds every delegate, replaying all intros.
    ListModel {
        id: dots
    }

    onPasswordChanged: {
        while (dots.count < root.password.length)
            dots.append({});
        if (dots.count > root.password.length)
            dotTrim.restart();
    }

    Timer {
        id: dotTrim
        interval: Style.lockDotFadeDuration
        onTriggered: {
            if (dots.count > root.password.length)
                dots.remove(root.password.length, dots.count - root.password.length);
        }
    }

    // Each screen's input box shakes on this.
    signal passwordRejected

    // fprintd 1.90 reports nothing on touch, only scan results. Each result fades out the
    // previous message before showing its own, so every scan reads as a fresh status.
    function showStatus(message: string): void {
        root.pendingStatus = message;
        statusTimer.stop();
        if (root.statusShown) {
            root.statusShown = false;
            statusSwap.restart();
        } else if (!statusSwap.running) {
            root.applyStatus();
        }
    }

    function applyStatus(): void {
        root.status = root.pendingStatus;
        root.statusShown = true;
        statusTimer.restart();
    }

    function clearStatus(): void {
        statusSwap.stop();
        statusTimer.stop();
        root.statusShown = false;
    }

    Timer {
        id: statusSwap
        interval: Style.lockStatusFadeDuration
        onTriggered: root.applyStatus()
    }

    Timer {
        id: statusTimer
        interval: Style.lockStatusTimeout
        onTriggered: root.statusShown = false
    }

    function submit(): void {
        if (root.password.length > 0 && !pam.active)
            pam.start();
    }

    // In/out transition. niri draws red behind lock surfaces, so a transparent surface can't reveal
    // the desktop: lock() snapshots every screen first, and the lock fades in over the snapshots.
    property bool capturing: false
    // Screen name -> ItemGrabResult; holding the result keeps its image url alive.
    property var snapshots: ({})
    // Fades in once the compositor confirms the lock (surfaces are up), out while unlocking.
    readonly property bool shown: sessionLock.locked && sessionLock.secure && !unlocking
    property bool unlocking: false

    function lock(): void {
        if (root.unlocking) {
            // Re-locked mid fade-out: cancel the unlock.
            unlockTimer.stop();
            root.unlocking = false;
            return;
        }
        if (sessionLock.locked || root.capturing)
            return;
        root.capturing = true;
        captureTimeout.restart();
    }

    function snapshotReady(name: string, result: var): void {
        if (!root.capturing)
            return;
        root.snapshots = Object.assign({}, root.snapshots, {
            [name]: result
        });
        if (Quickshell.screens.every(s => root.snapshots[s.name]))
            root.beginLock();
    }

    // Screens without a snapshot by the timeout lock without the background fade.
    function beginLock(): void {
        captureTimeout.stop();
        root.capturing = false;
        sessionLock.locked = true;
    }

    function unlock(): void {
        if (root.unlocking)
            return;
        root.unlocking = true;
        unlockTimer.restart();
    }

    Timer {
        id: captureTimeout
        interval: Style.lockCaptureTimeout
        onTriggered: root.beginLock()
    }

    Timer {
        id: unlockTimer
        interval: Style.lockFadeDuration
        onTriggered: sessionLock.locked = false
    }

    // ScreencopyView only captures inside a window, so each screen gets an invisible 1px one;
    // grabToImage still renders the view at full size.
    Variants {
        model: root.capturing ? Quickshell.screens : []

        PanelWindow {
            id: captureWindow
            required property ShellScreen modelData
            screen: modelData
            implicitWidth: 1
            implicitHeight: 1
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}

            ScreencopyView {
                width: captureWindow.modelData.width
                height: captureWindow.modelData.height
                captureSource: captureWindow.modelData
                onHasContentChanged: {
                    if (hasContent)
                        grabToImage(result => root.snapshotReady(captureWindow.modelData.name, result));
                }
            }
        }
    }

    IpcHandler {
        target: "lock"

        function lock(): void {
            root.lock();
        }
    }

    // Password check; only started on Enter.
    PamContext {
        id: pam
        config: "quickshell"

        onPamMessage: {
            if (responseRequired)
                respond(root.password);
        }

        onCompleted: result => {
            root.failed = result !== PamResult.Success;
            root.password = "";
            if (root.failed) {
                root.showStatus("Invalid password");
                root.passwordRejected();
            } else
                root.unlock();
        }
    }

    // Fingerprint check; runs for the whole lock alongside the password box, either one unlocks.
    PamContext {
        id: fingerprint
        config: "quickshell-fingerprint"

        // pam_fprintd prompts once the reader is listening. A run that ends without a prompt means
        // no reader, no enrolled prints, or no PAM service on this host: don't retry until next lock.
        property bool listening: false

        onPamMessage: {
            if (messageIsError)
                // e.g. "Failed to match fingerprint", "Place your finger on the reader again".
                root.showStatus(message);
            else
                listening = true;
        }

        onCompleted: result => {
            if (result === PamResult.Success)
                root.unlock();
            else if (listening && sessionLock.locked && !root.unlocking)
                // Scan timed out or hit max tries; keep listening. Deferred so the finished run tears down first.
                Qt.callLater(fingerprint.start);
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Mirrors the lock into logind's LockedHint: sleep waits for it, so it's only set once the fade-in
    // has covered the desktop snapshot.
    function setLockedHint(locked: bool): void {
        Quickshell.execDetached(["busctl", "--system", "call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto", "org.freedesktop.login1.Session", "SetLockedHint", "b", locked ? "true" : "false"]);
    }

    Timer {
        id: lockedHintTimer
        interval: Style.lockFadeDuration
        onTriggered: root.setLockedHint(true)
    }

    WlSessionLock {
        id: sessionLock

        onSecureChanged: {
            if (secure)
                lockedHintTimer.restart();
        }

        onLockedChanged: {
            if (locked) {
                fingerprint.listening = false;
                fingerprint.start();
            } else {
                pam.abort();
                fingerprint.abort();
                root.password = "";
                root.failed = false;
                root.clearStatus();
                root.unlocking = false;
                root.snapshots = {};
                lockedHintTimer.stop();
                root.setLockedHint(false);
            }
        }

        WlSessionLockSurface {
            id: surface
            color: Theme.background

            Image {
                anchors.fill: parent
                source: root.snapshots[surface.screen?.name]?.url ?? ""
            }

            // No snapshot: this fades over the same-colored surface, so the background just appears.
            Rectangle {
                anchors.fill: parent
                color: Theme.background
                opacity: root.shown ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Style.lockFadeDuration
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: 16
                opacity: root.shown ? 1 : 0

                // Rises into place while fading in, sinks back while fading out.
                transform: Translate {
                    y: root.shown ? 0 : Style.lockContentShift

                    Behavior on y {
                        NumberAnimation {
                            duration: Style.lockFadeDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Style.lockFadeDuration
                        easing.type: Easing.OutCubic
                    }
                }

                Text {
                    id: clockText
                    anchors.horizontalCenter: parent.horizontalCenter
                    // Digits have no descenders: drop the empty space below the baseline.
                    height: implicitHeight - clockMetrics.descent
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: Theme.foreground
                    font.family: Theme.fontFamily
                    font.pointSize: Style.lockClockSize

                    FontMetrics {
                        id: clockMetrics
                        font: clockText.font
                    }
                }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        // Follows the dot row, whose width animates per dot; never narrower than tall.
                        width: Math.max(height, dotRow.width + 2 * Style.lockInputPad)
                        height: input.implicitHeight + 2 * Style.lockInputPad
                        color: Theme.background
                        clip: true

                        transform: Translate {
                            id: shake
                        }

                        SequentialAnimation {
                            id: shakeAnim

                            NumberAnimation {
                                target: shake
                                property: "x"
                                to: Style.lockShakeDistance
                                duration: Style.lockShakeStepDuration
                            }
                            NumberAnimation {
                                target: shake
                                property: "x"
                                to: -Style.lockShakeDistance
                                duration: Style.lockShakeStepDuration * 2
                            }
                            NumberAnimation {
                                target: shake
                                property: "x"
                                to: Style.lockShakeDistance / 2
                                duration: Style.lockShakeStepDuration * 2
                            }
                            NumberAnimation {
                                target: shake
                                property: "x"
                                to: 0
                                duration: Style.lockShakeStepDuration
                            }
                        }

                        Connections {
                            target: root

                            function onPasswordRejected(): void {
                                shakeAnim.restart();
                            }
                        }

                        // Takes the keystrokes; the dots below draw the buffer so each can animate.
                        TextInput {
                            id: input
                            anchors.fill: parent
                            anchors.margins: Style.lockInputPad
                            verticalAlignment: TextInput.AlignVCenter
                            focus: true
                            enabled: !pam.active && !root.unlocking
                            echoMode: TextInput.Password
                            color: "transparent"
                            selectionColor: "transparent"
                            selectedTextColor: "transparent"
                            cursorDelegate: Item {}
                            font.family: Theme.monoFamily
                            font.pointSize: Theme.fontSize
                            clip: true

                            // Typing doesn't break this binding; it resyncs when the buffer is cleared.
                            text: root.password
                            onTextEdited: {
                                root.password = text;
                                root.failed = false;
                            }
                            onAccepted: root.submit()
                            Keys.onEscapePressed: root.password = ""
                        }

                        Row {
                            id: dotRow
                            anchors.centerIn: parent

                            Repeater {
                                model: dots

                                // Grows in on type; on delete fades and collapses so the rest re-center.
                                Text {
                                    required property int index
                                    property bool born: false
                                    readonly property bool live: born && index < root.password.length

                                    width: live ? implicitWidth + Style.lockDotSpacing : 0
                                    horizontalAlignment: Text.AlignHCenter
                                    text: "\u25CF"
                                    color: Theme.foreground
                                    font: input.font
                                    opacity: live ? 1 : 0
                                    scale: live ? 1 : Style.lockDotScale / 100
                                    Component.onCompleted: born = true

                                    Behavior on width {
                                        NumberAnimation {
                                            duration: Style.lockDotFadeDuration
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: Style.lockDotFadeDuration
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                    Behavior on scale {
                                        NumberAnimation {
                                            duration: Style.lockDotFadeDuration
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Placeholder space keeps the layout from shifting when a status appears.
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.status || " "
                        color: Theme.red
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSize
                        opacity: root.statusShown ? 1 : 0

                        // Drops into place while fading in, lifts back up while fading out.
                        transform: Translate {
                            y: root.statusShown ? 0 : -Style.lockStatusShift

                            Behavior on y {
                                NumberAnimation {
                                    duration: Style.lockStatusFadeDuration
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Style.lockStatusFadeDuration
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }
        }
    }
}
