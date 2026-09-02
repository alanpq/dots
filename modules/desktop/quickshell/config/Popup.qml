import Quickshell
import Quickshell.Wayland
import QtQuick

// A full-screen overlay catches outside clicks, including on niri's parent bar.
// Keep it mapped with an empty mask when closed: remapping can race pointer
// entry and lose hover events.
PanelWindow {
    id: root

    // The window pins the overlay to the anchor's screen.
    property Item anchorItem: null
    required property var anchorWindow

    property int margin: Style.gap

    // When false, outside clicks remain blocked but do not dismiss the popup.
    property bool dismissOnOutsideClick: true

    property color surfaceColor: Theme.surface
    property color borderColor: Theme.selection
    property int borderWidth: Style.popupBorderWidth
    property int radius: Style.sectionRadius

    default property alias content: body.data

    property bool opened: false

    visible: true
    color: "transparent"
    screen: anchorWindow ? anchorWindow.screen : null

    // Ignore the bar's exclusive zone so the catcher also covers the bar.
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell-popup"

    mask: Region {
        item: root.opened ? catcher : null
    }

    // Resolve at open time: mapToItem bindings do not track anchor movement.
    property real originX: 0
    property real originY: 0

    function open() {
        if (anchorItem) {
            const p = anchorItem.mapToItem(null, 0, anchorItem.height + margin);
            originX = p.x;
            originY = p.y;
        }
        opened = true;
    }
    function close() {
        opened = false;
    }

    data: [
        MouseArea {
            id: catcher
            anchors.fill: parent
            visible: root.opened
            onPressed: if (root.dismissOnOutsideClick)
                root.close()
        },

        Rectangle {
            id: surface

            visible: root.opened
            x: Math.round(Math.max(0, Math.min(root.originX, root.width - width)))
            y: Math.round(Math.max(0, Math.min(root.originY, root.height - height)))
            width: body.implicitWidth + 2 * root.borderWidth
            height: body.implicitHeight + 2 * root.borderWidth
            color: root.surfaceColor
            radius: root.radius
            border.color: root.borderColor
            border.width: root.borderWidth

            // Prevent clicks on padding and gaps from reaching the catcher.
            MouseArea {
                anchors.fill: parent
            }

            Item {
                id: body
                anchors.fill: parent
                anchors.margins: root.borderWidth
                implicitWidth: childrenRect.width
                implicitHeight: childrenRect.height
            }
        },

        // Escape to dismiss (once the overlay has keyboard focus).
        Item {
            anchors.fill: parent
            focus: root.opened
            Keys.onEscapePressed: root.close()
        }
    ]
}
