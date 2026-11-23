pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

// Show upcoming overlap groups in the bar and the full day in the agenda.
Section {
    id: root

    required property var panelWindow

    property var agenda: []

    // Upcoming overlap groups: [{ head: event, extra: int }].
    property var groups: []

    readonly property int maxGroups: 3

    visible: agenda.length > 0

    function startOfToday() {
        const n = new Date();
        return new Date(n.getFullYear(), n.getMonth(), n.getDate());
    }

    function isToday(e) {
        const dayStart = root.startOfToday().getTime();
        const dayEnd = dayStart + 86400000;
        const s = Date.parse(e.start);
        const en = Date.parse(e.end);
        return s < dayEnd && en > dayStart;
    }

    // Crossing midnight alone does not make an event multi-day.
    function isMultiDay(e) {
        return Date.parse(e.end) - Date.parse(e.start) >= 86400000;
    }

    // Exclude all-day and multi-day events to keep the highlight meaningful.
    // Reading now keeps bindings current between fetches.
    function isOngoing(e) {
        if (e.allDay || root.isMultiDay(e))
            return false;
        return Date.parse(e.start) <= root.now && root.now < Date.parse(e.end);
    }

    // Tick independently of fetches to keep relative labels current.
    property double now: Date.now()

    function timeLabel(e) {
        const diffMin = Math.round((new Date(e.start).getTime() - root.now) / 60000);
        if (diffMin <= 0)
            return "now";
        if (diffMin < 60)
            return "in " + diffMin + " min";
        return "in " + Math.round(diffMin / 60) + " hr";
    }

    // Cluster upcoming timed events per calendar so one calendar cannot hide another.
    // All-day and multi-day events remain in the agenda only.
    function rebuild(events) {
        const today = events.filter(e => root.isToday(e));
        root.agenda = today;

        const now = Date.now();
        const out = [];
        const open = {}; // calendar key -> { group, end }
        for (const e of today) {
            if (e.allDay || root.isMultiDay(e) || Date.parse(e.end) <= now)
                continue;
            const start = Date.parse(e.start);
            const end = Date.parse(e.end);
            const key = e.account + "\u0000" + e.calendar;
            const c = open[key];
            if (!c || start >= c.end) {
                const group = {
                    head: e,
                    extra: 0
                };
                open[key] = {
                    group: group,
                    end: end
                };
                out.push(group);
            } else {
                c.group.extra += 1;
                c.end = Math.max(c.end, end);
            }
        }
        root.groups = out.slice(0, root.maxGroups);
    }

    Process {
        id: fetch
        command: ["quickshell-calendar"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.rebuild(JSON.parse(this.text));
                } catch (e) {
                    root.agenda = [];
                    root.groups = [];
                }
            }
        }
    }

    Component.onCompleted: fetch.running = true

    Timer {
        interval: 300000
        running: true
        repeat: true
        onTriggered: fetch.running = true
    }

    // Align the first tick to the next minute.
    Timer {
        interval: 60000 - (Date.now() % 60000)
        running: true
        repeat: true
        onTriggered: {
            root.now = Date.now();
            interval = 60000;
        }
    }

    MouseArea {
        id: handle
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: bar.implicitWidth
        implicitHeight: bar.implicitHeight
        cursorShape: Qt.PointingHandCursor
        onClicked: agendaPopup.opened ? agendaPopup.close() : agendaPopup.open()

        Row {
            id: bar
            spacing: Style.sectionSpacing

            // Keep a handle visible even when nothing is upcoming.
            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.accent
                font.family: Theme.monoFamily
                font.pointSize: Theme.fontSize
                text: "\uf073" // nerd font calendar
            }

            Repeater {
                model: root.groups

                delegate: Row {
                    id: group
                    required property var modelData
                    required property int index

                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Style.sectionSpacing

                    Text {
                        visible: group.index > 0
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.muted
                        font.family: Theme.monoFamily
                        font.pointSize: Theme.fontSize
                        text: "\u00B7"
                    }

                    Rectangle {
                        id: chip
                        readonly property bool ongoing: root.isOngoing(group.modelData.head)
                        readonly property int hPad: ongoing ? Style.calNowPadH : 0
                        readonly property int vPad: ongoing ? Style.calNowPadV : 0

                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: chipRow.implicitWidth + 2 * hPad
                        implicitHeight: chipRow.implicitHeight + 2 * vPad
                        color: ongoing ? Theme.selection : "transparent"

                        Row {
                            id: chipRow
                            anchors.centerIn: parent
                            spacing: Style.sectionSpacing

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                color: Theme.accent
                                font.family: Theme.monoFamily
                                font.pointSize: Theme.fontSize
                                font.bold: chip.ongoing
                                text: root.timeLabel(group.modelData.head)
                            }

                            Item {
                                anchors.verticalCenter: parent.verticalCenter
                                implicitWidth: Math.min(title.implicitWidth, Style.calTitleMaxWidth)
                                implicitHeight: title.implicitHeight

                                Text {
                                    id: title
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                    color: Theme.foreground
                                    font.family: Theme.monoFamily
                                    font.pointSize: Theme.fontSize
                                    font.bold: chip.ongoing
                                    text: group.modelData.head.title
                                }
                            }

                            Text {
                                visible: group.modelData.extra > 0
                                anchors.verticalCenter: parent.verticalCenter
                                color: Theme.muted
                                font.family: Theme.monoFamily
                                font.pointSize: Theme.fontSize
                                text: "+" + group.modelData.extra + (group.modelData.extra === 1 ? " other" : " others")
                            }
                        }
                    }
                }
            }
        }
    }

    Popup {
        id: agendaPopup
        anchorWindow: root.panelWindow
        anchorItem: root

        // Reopen with the list only.
        onOpenedChanged: if (!opened)
            agendaView.selected = null

        CalendarAgenda {
            id: agendaView
            calendar: root
            events: root.agenda
        }
    }
}
