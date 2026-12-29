import QtQuick
import "../../services"

// Clean launcher rows with crisp monogram initial badges and soft tonal
// selection — zero border lines, zero terminal styling.
ListView {
	id: list

	property var controller: null

	signal activated(var item)

	model: list.controller ? list.controller.results : []
	spacing: 3
	clip: true
	boundsBehavior: Flickable.StopAtBounds

	delegate: Item {
		id: row

		required property var modelData
		required property int index

		readonly property bool selected: list.controller !== null && index === list.controller.selected
		readonly property bool hovered: rowMouse.containsMouse
		readonly property string initial: {
			const name = row.modelData && row.modelData.name ? String(row.modelData.name).trim() : ""
			return name.length > 0 ? name.charAt(0).toUpperCase() : "·"
		}

		width: list.width
		height: 44

		Rectangle {
			anchors.fill: parent
			radius: 9
			color: row.selected
				? UiPrefs.surfaceSelected
				: (row.hovered ? UiPrefs.surfaceRaised : "transparent")
		}

		Row {
			anchors {
				fill: parent
				leftMargin: 10
				rightMargin: 12
			}
			spacing: 12

			Rectangle {
				width: 28
				height: 28
				radius: 8
				anchors.verticalCenter: parent.verticalCenter
				color: row.selected ? Qt.alpha(Colors.accent, 0.24) : UiPrefs.surfaceRaised

				Text {
					anchors.centerIn: parent
					text: row.initial
					color: row.selected ? Colors.accent : Qt.alpha(Colors.foreground, 0.62)
					font.family: UiPrefs.displayFont
					font.pixelSize: 12
					font.weight: Font.Bold
				}
			}

			Column {
				width: Math.max(0, parent.width - 40)
				anchors.verticalCenter: parent.verticalCenter
				spacing: 0

				Text {
					width: parent.width
					text: row.modelData.name || ""
					color: row.selected ? Colors.foreground : Qt.alpha(Colors.foreground, 0.88)
					elide: Text.ElideRight
					textFormat: Text.PlainText
					font.family: UiPrefs.font
					font.pixelSize: 13
					font.weight: row.selected ? Font.DemiBold : Font.Medium
				}

				Text {
					width: parent.width
					visible: text !== ""
					text: row.modelData.subtitle || ""
					color: row.selected ? Qt.alpha(Colors.foreground, 0.62) : Qt.alpha(Colors.foreground, 0.38)
					elide: Text.ElideRight
					textFormat: Text.PlainText
					font.family: UiPrefs.font
					font.pixelSize: 11
				}
			}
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
