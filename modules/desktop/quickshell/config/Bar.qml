import Quickshell
import QtQuick

PanelWindow {
    id: panel
    required property var modelData
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Style.barHeight
    color: "transparent"

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: Style.gap
        height: parent.height
        spacing: Style.gap

        Calendar {
            panelWindow: panel
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        height: parent.height
        spacing: Style.gap

        Media {}
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Style.gap
        height: parent.height
        spacing: Style.gap

        Battery {}

        Brightness {}

        Volume {
            panelWindow: panel
        }

        Tray {
            panelWindow: panel
        }

        Section {
            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.foreground
                font.family: Theme.monoFamily
                font.pointSize: Theme.fontSize
                text: Qt.formatDateTime(clock.date, "ddd d MMM")
            }
        }

        Section {
            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.accent
                font.family: Theme.monoFamily
                font.pointSize: Theme.fontSize
                text: Qt.formatDateTime(clock.date, "HH:mm:ss")
            }
        }
    }
}
