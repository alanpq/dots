pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Services.SystemTray
import QtQuick

// Clip the icon strip as it slides out from behind the fixed toggle.
Section {
    id: root

    required property var panelWindow

    property var menuHandle: null
    property Item menuAnchor: null

    visible: SystemTray.items.values.length > 0

    Item {
        id: tray
        property bool expanded: false

        implicitHeight: Style.trayIconSize
        implicitWidth: btn.width + reveal.width

        Item {
            id: reveal
            anchors.right: btn.left
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height
            clip: true
            width: tray.expanded ? (iconsRow.implicitWidth + Style.traySlotGap) : 0

            Behavior on width {
                NumberAnimation {
                    duration: Style.trayExpandDuration
                    easing.type: Easing.OutCubic
                }
            }

            Row {
                id: iconsRow
                anchors.right: parent.right
                anchors.rightMargin: Style.traySlotGap
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.traySlotGap

                Repeater {
                    model: SystemTray.items

                    delegate: Item {
                        id: iconRoot
                        required property var modelData
                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: Style.trayIconSize
                        implicitHeight: Style.trayIconSize

                        Image {
                            anchors.fill: parent
                            source: iconRoot.modelData.icon
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }

                        MouseArea {
                            id: trayMouse
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.LeftButton)
                                    iconRoot.modelData.activate();
                                else if (mouse.button === Qt.MiddleButton)
                                    iconRoot.modelData.secondaryActivate();
                                else if (mouse.button === Qt.RightButton && iconRoot.modelData.hasMenu) {
                                    root.menuHandle = iconRoot.modelData.menu;
                                    root.menuAnchor = iconRoot;
                                    trayMenu.open();
                                }
                            }
                        }
                    }
                }
            }
        }

        // Keep the toggle above the sliding icons.
        Text {
            id: btn
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            z: 1
            color: Theme.foreground
            font.family: Theme.monoFamily
            font.pointSize: Theme.fontSize + Style.trayToggleFontBump
            font.bold: true
            text: tray.expanded ? "\u00BB" : "\u00AB"

            MouseArea {
                anchors.fill: parent
                onClicked: tray.expanded = !tray.expanded
            }
        }
    }

    Popup {
        id: trayMenu
        anchorWindow: root.panelWindow
        anchorItem: root.menuAnchor

        MenuView {
            handle: root.menuHandle
            onCloseRequested: trayMenu.close()
        }
    }
}
