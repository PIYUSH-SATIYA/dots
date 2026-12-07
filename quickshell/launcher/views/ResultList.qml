import QtQuick
import Quickshell
import Quickshell.Widgets
import "../../services"

// One row per launcher result for list-style modes (apps, files, keybinds,
// clipboard, themes, web, runner, windows).
ListView {
	id: list

	property var items: []
	property int selectedIndex: 0

	signal activated(var item)

	model: list.items
	spacing: 1
	clip: true
	boundsBehavior: Flickable.StopAtBounds

	onCountChanged: {
		if (list.selectedIndex >= count)
			list.selectedIndex = Math.max(0, count - 1)
	}

	delegate: Rectangle {
		id: itemRow

		required property var modelData
		required property int index
		readonly property bool showIcon: modelData.kind !== "clipboard" && modelData.kind !== "theme" && modelData.kind !== "wallpaper"

		width: list.width
		height: modelData.kind === "theme" ? 32 : 44
		radius: 6
		color: index === list.selectedIndex
			? Qt.alpha(Colors.foreground, 0.10)
			: (rowMouse.containsMouse ? Qt.alpha(Colors.foreground, 0.045) : "transparent")

		Row {
			anchors {
				fill: parent
				leftMargin: 10
				rightMargin: 10
			}
			spacing: itemRow.showIcon ? 10 : 0

			Item {
				width: 28
				height: 28
				visible: itemRow.showIcon
				anchors.verticalCenter: parent.verticalCenter

				IconImage {
					id: itemIcon

					anchors.fill: parent
					source: Quickshell.iconPath(itemRow.modelData.icon || "", true)
					visible: source !== ""
				}

				Text {
					anchors.centerIn: parent
					visible: itemIcon.source === ""
					text: itemRow.modelData.glyph || "󰈔"
					color: Colors.foreground
					font.family: "CaskaydiaCove Nerd Font Propo"
					font.pixelSize: 20
					font.weight: Font.DemiBold
				}
			}

			Column {
				width: parent.width - (itemRow.showIcon ? 38 : 0)
				anchors.verticalCenter: parent.verticalCenter
				spacing: 2

				Text {
					width: parent.width
					text: itemRow.modelData.name || ""
					color: Colors.foreground
					elide: Text.ElideRight
					textFormat: Text.PlainText
					font.family: "Inter"
					font.pixelSize: 13
					font.weight: Font.Medium
				}

				Text {
					width: parent.width
					visible: text !== ""
					text: itemRow.modelData.subtitle || ""
					color: Colors.muted
					elide: Text.ElideRight
					textFormat: Text.PlainText
					font.family: "Inter"
					font.pixelSize: 11
					font.weight: Font.Normal
				}
			}
		}

		MouseArea {
			id: rowMouse

			anchors.fill: parent
			hoverEnabled: true
			cursorShape: Qt.PointingHandCursor
			onClicked: list.activated(itemRow.modelData)
		}
	}
}
