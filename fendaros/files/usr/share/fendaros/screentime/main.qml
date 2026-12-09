/*
    FendarOS Screen Time: today (by hour) and this week (by day), and the apps
    you used most. The backend (fendaros-screentime, Python) reads the numbers.

    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.ApplicationWindow {
    id: win

    required property var backend
    readonly property color accent: "#8b5cf6"
    property bool week: backend.startOnWeek
    readonly property var view: week ? backend.data.week : backend.data.today

    title: "Screen Time"
    width: Kirigami.Units.gridUnit * 30
    height: Kirigami.Units.gridUnit * 40
    minimumWidth: Kirigami.Units.gridUnit * 24
    minimumHeight: Kirigami.Units.gridUnit * 28
    pageStack.globalToolBar.style: Kirigami.ApplicationHeaderStyle.None
    pageStack.initialPage: page

    function duration(s) {
        const m = Math.floor(s / 60);
        if (m < 1) {
            return s > 0 ? "under a minute" : "0 min";
        }
        return m >= 60 ? Math.floor(m / 60) + " h " + (m % 60) + " min" : m + " min";
    }

    Timer { interval: 60000; running: true; repeat: true; onTriggered: win.backend.refresh() }

    Kirigami.ScrollablePage {
        id: page
        title: "Screen Time"

        ColumnLayout {
            spacing: Kirigami.Units.gridUnit

            RowLayout {
                Layout.fillWidth: true
                Kirigami.Heading { text: "Screen Time"; level: 1; font.weight: Font.Bold; Layout.fillWidth: true }
                QQC2.TabBar {
                    currentIndex: win.week ? 1 : 0
                    onCurrentIndexChanged: win.week = currentIndex === 1
                    QQC2.TabButton { text: "Today"; width: implicitWidth }
                    QQC2.TabButton { text: "This week"; width: implicitWidth }
                }
            }

            // the big number
            ColumnLayout {
                spacing: 0
                QQC2.Label {
                    text: win.week ? "Daily average" : "Today"
                    opacity: 0.7
                }
                QQC2.Label {
                    text: win.duration(win.week ? win.view.average : win.view.total)
                    font.pixelSize: Kirigami.Units.gridUnit * 2.2
                    font.weight: Font.Bold
                }
                QQC2.Label {
                    visible: win.week && win.view.lastWeekAverage > 0
                    readonly property real change: win.view.lastWeekAverage > 0 ? (win.view.average - win.view.lastWeekAverage) / win.view.lastWeekAverage * 100 : 0
                    text: Math.abs(change) < 1 ? "About the same as last week"
                          : Math.round(Math.abs(change)) + "% " + (change > 0 ? "more" : "less") + " than last week"
                    color: change > 0 ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.positiveTextColor
                }
            }

            // the chart: hours of today, or days of this week
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Kirigami.Units.gridUnit * 10
                radius: 14
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.05)

                Item {
                    id: chart
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.largeSpacing * 2
                    anchors.bottomMargin: Kirigami.Units.largeSpacing * 3 + Kirigami.Units.gridUnit
                    readonly property var values: win.week ? win.view.days.map(d => d.seconds) : win.view.hours
                    readonly property real peak: Math.max(60, ...values)
                    readonly property int n: values.length

                    Row {
                        anchors.fill: parent
                        spacing: win.week ? Kirigami.Units.gridUnit * 0.9 : 3
                        Repeater {
                            model: chart.n
                            Item {
                                required property int index
                                width: (chart.width - (chart.n - 1) * parent.spacing) / chart.n
                                height: chart.height
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: Math.max(2, parent.height * chart.values[index] / chart.peak)
                                    radius: Math.min(width / 2, 5)
                                    color: win.week && win.view.days[index].today ? win.accent
                                           : Qt.rgba(0.545, 0.361, 0.965, chart.values[index] > 0 ? 0.55 : 0.18)
                                }
                                QQC2.Label {
                                    anchors.top: parent.bottom
                                    anchors.topMargin: Kirigami.Units.smallSpacing
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    visible: win.week || index % 6 === 0
                                    text: win.week ? win.view.days[index].label : (index === 0 ? "12 am" : index === 12 ? "12 pm" : (index % 12) + (index < 12 ? " am" : " pm"))
                                    font: Kirigami.Theme.smallFont
                                    opacity: 0.7
                                }
                            }
                        }
                    }
                }
            }

            Kirigami.Heading { text: "Most used"; level: 3; Layout.topMargin: Kirigami.Units.smallSpacing }

            QQC2.Label {
                visible: win.view.apps.length === 0
                text: "Nothing yet. Use your PC for a while and the apps you use show up here."
                opacity: 0.7
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }

            Repeater {
                model: win.view.apps
                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.largeSpacing
                    Kirigami.Icon {
                        source: modelData.icon
                        fallback: "application-x-executable"
                        Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                        Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        RowLayout {
                            QQC2.Label { text: modelData.name; Layout.fillWidth: true; elide: Text.ElideRight }
                            QQC2.Label { text: win.duration(modelData.seconds); opacity: 0.7 }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 6
                            radius: 3
                            color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
                            Rectangle {
                                width: parent.width * Math.min(1, modelData.share)
                                height: parent.height
                                radius: 3
                                color: win.accent
                            }
                        }
                    }
                }
            }

            QQC2.Label {
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.gridUnit
                wrapMode: Text.Wrap
                font: Kirigami.Theme.smallFont
                opacity: 0.6
                text: "Counted on this PC only, while the screen is unlocked. A summary of each week pops up on Monday."
            }
        }
    }
}
