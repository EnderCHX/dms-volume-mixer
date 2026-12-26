import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Services
import qs.DCommon.Widgets
import "Routing.js" as Routing

Column {
    id: selector
    required property var nodes
    required property var outputs
    property bool expanded: false
    property var snapshot: null
    property string errorText: ""
    readonly property var routes: snapshot ? Routing.routes(nodes, snapshot[0], snapshot[1]) : []
    readonly property bool complete: nodes.length > 0 && routes.length === nodes.length
    readonly property bool busy: query.running || move.running
    readonly property string current: complete && routes.every(r => r.output === routes[0].output)
        ? (routes[0].output || "") : ""
    spacing: Theme.spacingXS

    function refresh() {
        if (busy)
            return;
        snapshot = null;
        errorText = "";
        query.running = true;
    }

    function selectOutput(name) {
        if (!complete || busy)
            return;
        const ids = routes.filter(r => r.output !== name).map(r => String(r.index));
        if (!ids.length) {
            expanded = false;
            return;
        }
        // Pass all device names and indexes as arguments, never as shell code.
        move.command = ["sh", "-c",
            'target=$1; shift; rc=0; for id do pactl move-sink-input "$id" "$target" || rc=1; done; exit "$rc"',
            "volume-mixer", name].concat(ids);
        move.running = true;
    }

    Process {
        id: query
        command: ["sh", "-ec",
            "printf '['; pactl -f json list sink-inputs; printf ','; pactl -f json list sinks; printf ']'"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    if (data.length === 2 && data.every(Array.isArray))
                        selector.snapshot = data;
                } catch (e) {
                    selector.errorText = "Cannot read outputs. Check pactl."
                }
            }
        }
        onExited: code => {
            if (code !== 0)
                selector.errorText = "Cannot read outputs. Check pactl."
        }
    }

    Process {
        id: move
        onExited: code => {
            selector.snapshot = null;
            if (code === 0)
                selector.expanded = false;
            else
                selector.errorText = "Some streams could not move. Reopen to retry."
        }
    }

    Rectangle {
        width: parent.width
        height: 30
        radius: Theme.cornerRadius
        color: toggle.containsMouse ? Theme.primaryHover : Theme.nestedSurface
        Row {
            anchors.fill: parent
            anchors.leftMargin: Theme.spacingM
            anchors.rightMargin: Theme.spacingM
            spacing: Theme.spacingS
            DIcon {
                id: icon
                name: "speaker"
                size: Theme.iconSize - 6
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.primary
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - icon.width - arrow.width - 2 * parent.spacing
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
                elide: Text.ElideRight
                text: {
                    if (!selector.expanded) return "Output device";
                    if (selector.busy) return "Updating…";
                    if (selector.errorText) return selector.errorText;
                    if (!selector.complete) return "Stream unavailable. Reopen to retry.";
                    if (!selector.outputs.length) return "No available outputs";
                    const device = selector.outputs.find(d => d.name === selector.current);
                    return device ? AudioService.displayName(device) : "Select output device";
                }
            }
            DIcon {
                id: arrow
                name: selector.expanded ? "expand_less" : "expand_more"
                size: Theme.iconSize - 4
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.surfaceVariantText
            }
        }
        MouseArea {
            id: toggle
            anchors.fill: parent
            enabled: !selector.busy
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                selector.expanded = !selector.expanded;
                if (selector.expanded)
                    selector.refresh();
            }
        }
    }

    Repeater {
        model: ScriptModel {
            values: selector.expanded && selector.complete ? selector.outputs : []
        }
        delegate: DeviceRow {
            required property var modelData
            node: modelData
            enabled: !selector.busy
            isActive: modelData.name === selector.current
            onActivated: selector.selectOutput(modelData.name)
        }
    }
}
