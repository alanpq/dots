import Quickshell
import Quickshell.Io
import QtQuick

// Backlight sysfs files lack inotify events, so poll and reload after writes.
Section {
    id: root

    property string device: ""
    property int rawCurrent: 0
    property int rawMax: 0
    readonly property real fraction: root.rawMax > 0 ? Math.max(0, Math.min(1, root.rawCurrent / root.rawMax)) : 0
    readonly property int percent: Math.round(root.fraction * 100)
    readonly property int step: 5

    visible: root.device !== "" && root.rawMax > 0

    function adjust(up) {
        if (root.device === "")
            return;
        setter.command = ["brightnessctl", "-c", "backlight", "set", up ? ("+" + root.step + "%") : (root.step + "%-")];
        setter.running = true;
    }

    // One-shot discovery: "device,class,current,percent,max".
    Process {
        running: true
        command: ["brightnessctl", "-m", "-c", "backlight", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = this.text.trim().split("\n").pop();
                const f = line ? line.split(",") : [];
                if (f.length >= 5) {
                    root.rawCurrent = parseInt(f[2]) || 0;
                    root.rawMax = parseInt(f[4]) || 0;
                    root.device = f[0];
                }
            }
        }
    }

    FileView {
        id: brightnessFile
        path: root.device ? "/sys/class/backlight/" + root.device + "/brightness" : ""
        onLoaded: root.rawCurrent = parseInt(this.text().trim()) || root.rawCurrent
    }

    Process {
        id: setter
        onExited: brightnessFile.reload()
    }

    Timer {
        running: root.device !== ""
        interval: 1000
        repeat: true
        onTriggered: brightnessFile.reload()
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.foreground
        font.family: Theme.monoFamily
        font.pointSize: Theme.fontSize
        text: "\uf185 " + root.percent + "%" // nf-fa-sun_o

        MouseArea {
            anchors.fill: parent
            onWheel: wheel => {
                root.adjust(wheel.angleDelta.y > 0);
                wheel.accepted = true;
            }
        }
    }
}
