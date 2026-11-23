pragma ComponentBehavior: Bound
import QtQuick

Row {
    id: root

    required property Calendar calendar

    property var events: []

    // Clear stale selections when the list refreshes.
    property var selected: null
    onEventsChanged: selected = null

    // Keep content visible during the closing slide.
    property var shown: null
    onSelectedChanged: if (selected !== null)
        shown = selected

    readonly property bool showAccounts: {
        const seen = {};
        for (const e of root.events)
            seen[e.account] = true;
        return Object.keys(seen).length > 1;
    }

    spacing: 0

    Column {
        id: list
        width: Style.calListWidth
        topPadding: Style.calPopupPad
        bottomPadding: Style.calPopupPad
        spacing: Style.calAgendaSpacing

        Text {
            leftPadding: Style.calRowHPad
            rightPadding: Style.calRowHPad
            color: Theme.muted
            font.family: Theme.monoFamily
            font.pointSize: Theme.fontSize
            text: Qt.formatDateTime(new Date(), "dddd, d MMMM")
        }

        Repeater {
            model: root.events

            delegate: Rectangle {
                id: rowBg
                required property var modelData

                readonly property bool past: Date.parse(modelData.end) <= root.calendar.now
                readonly property bool ongoing: root.calendar.isOngoing(modelData)

                width: list.width
                implicitHeight: Math.max(time.implicitHeight, title.implicitHeight) + 2 * Style.calRowVPad
                // Hover/selection wins over the in-progress tint so both stay legible.
                color: (rowMouse.containsMouse || root.selected === modelData) ? Theme.selection : ongoing ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, Style.calNowTintAlpha) : "transparent"

                Text {
                    id: time
                    anchors.left: parent.left
                    anchors.leftMargin: Style.calRowHPad
                    anchors.verticalCenter: parent.verticalCenter
                    width: Style.calTimeWidth
                    color: rowBg.past ? Theme.muted : Theme.accent
                    font.family: Theme.monoFamily
                    font.pointSize: Theme.fontSize
                    text: rowBg.modelData.allDay ? "all day" : Qt.formatDateTime(new Date(rowBg.modelData.start), "HH:mm")
                }

                Text {
                    id: account
                    visible: root.showAccounts
                    anchors.right: parent.right
                    anchors.rightMargin: Style.calRowHPad
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.muted
                    font.family: Theme.monoFamily
                    font.pointSize: Theme.fontSize
                    text: rowBg.modelData.account
                }

                Text {
                    id: title
                    anchors.left: time.right
                    anchors.leftMargin: Style.calAgendaColGap
                    anchors.right: account.visible ? account.left : parent.right
                    anchors.rightMargin: account.visible ? Style.calAgendaColGap : Style.calRowHPad
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    color: rowBg.past ? Theme.muted : Theme.foreground
                    font.family: Theme.monoFamily
                    font.bold: rowBg.ongoing
                    font.pointSize: Theme.fontSize
                    text: rowBg.modelData.title
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected = (root.selected === rowBg.modelData ? null : rowBg.modelData)
                }
            }
        }
    }

    // Delay vertical collapse until the closing slide finishes.
    Item {
        id: slot
        clip: true
        width: root.selected !== null ? body.implicitWidth : 0
        height: width > 0 ? body.implicitHeight : 0

        Behavior on width {
            NumberAnimation {
                duration: Style.calSlideDuration
                easing.type: Easing.OutCubic
            }
        }

        Row {
            id: body
            anchors.left: parent.left
            anchors.top: parent.top
            spacing: 0

            Rectangle {
                width: Style.popupBorderWidth
                height: detail.implicitHeight
                color: Theme.selection
            }

            CalendarEventDetail {
                id: detail
                event: root.shown
            }
        }
    }
}
