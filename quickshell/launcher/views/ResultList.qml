import QtQuick
import "../../services"

// Editorial launcher rows: quiet hairline dividers, a thin 2px left accent rail
// and soft tint on the selected row — no harsh inverse white blocks.
ListView {
	id: list

	property var controller: null

	signal activated(var item)

	model: list.controller ? list.controller.results : []
	spacing: 0
	clip: true
	boundsBehavior: Flickable.StopAtBounds

	delegate: Item {
		id: row

		required property var modelData
		required property int index

		readonly property bool selected: list.controller !== null && index === list.controller.selected
		readonly property bool hovered: rowMouse.containsMouse
		readonly property bool hasSubtitle: !!(row.modelData && row.modelData.subtitle)

		width: list.width
		height: 40

		Rectangle {
			anchors.fill: parent
			color: row.selected
				? Qt.alpha(Colors.accent, 0.11)
				: (row.hovered ? Qt.alpha(Colors.foreground, 0.05) : "transparent")

			Behavior on color {
				ColorAnimation {
					duration: 90
					easing.type: Easing.OutCubic
				}
			}
		}

		// Crisp left accent rail for selection.
		Rectangle {
			anchors {
				left: parent.left
				top: parent.top
				bottom: parent.bottom
			}
			width: 2
			color: Colors.accent
			opacity: row.selected ? 1 : 0
		}

		Row {
			anchors {
				fill: parent
				leftMargin: 24
				rightMargin: 24
			}
			spacing: 16

			Text {
				width: row.hasSubtitle ? Math.round(parent.width * 0.48) : parent.width
				height: parent.height
				text: row.modelData.name || ""
				color: row.selected ? Colors.foreground : Qt.alpha(Colors.foreground, 0.84)
				verticalAlignment: Text.AlignVCenter
				elide: Text.ElideRight
				textFormat: Text.PlainText
				font.family: "CaskaydiaCove Nerd Font Propo"
				font.pixelSize: 14
				font.weight: row.selected ? Font.DemiBold : Font.Medium
			}

			Text {
				visible: row.hasSubtitle
				width: Math.max(0, parent.width - Math.round(parent.width * 0.48) - 16)
				height: parent.height
				text: row.modelData.subtitle || ""
				color: row.selected ? Qt.alpha(Colors.foreground, 0.72) : Qt.alpha(Colors.foreground, 0.50)
				horizontalAlignment: Text.AlignRight
				verticalAlignment: Text.AlignVCenter
				elide: Text.ElideRight
				textFormat: Text.PlainText
				font.family: "CaskaydiaCove Nerd Font Mono"
				font.pixelSize: 11
			}
		}

		Rectangle {
			anchors {
				left: parent.left
				right: parent.right
				bottom: parent.bottom
				leftMargin: 24
				rightMargin: 24
			}
			height: 1
			color: Qt.alpha(Colors.foreground, 0.06)
		}

		MouseArea {
			id: rowMouse

			anchors.fill: parent
			hoverEnabled: true
			cursorShape: Qt.PointingHandCursor
			onClicked: list.activated(row.modelData)
		}
	}
}
