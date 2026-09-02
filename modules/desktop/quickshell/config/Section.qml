import Quickshell
import QtQuick

// Flush with the bottom so niri's gap sets the spacing below the bar.
Rectangle {
    default property alias content: body.data

    color: Theme.surface
    radius: Style.sectionRadius
    height: parent.height - Style.gap
    anchors.bottom: parent.bottom
    implicitWidth: body.implicitWidth + 2 * Style.sectionHPad

    Row {
        id: body
        anchors.centerIn: parent
        spacing: Style.sectionSpacing
    }
}
