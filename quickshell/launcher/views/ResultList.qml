import QtQuick
import "../../services"

// Border-free launcher list: breathing room and soft tonal selection instead of
// box borders or hairline dividers on every row.
ListView {
	id: list

	property var controller: null

	signal activated(var item)

	model: list.controller ? list.controller.results : []
	spacing: 2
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
		height: 38

		Rectangle {
			anchors {
				fill: parent
				leftMargin: 4
				rightMargin: 4
			}
			radius: 7
			color: row.selected
				? UiPrefs.surfaceSelected
				: (row.hovered ? UiPrefs.surfaceRaised : "transparent")
		}

		Row {
			anchors {
				fill: parent
				leftMargin: 16
				rightMargin: 16
			}
			spacing: 16

			Text {
				width: row.hasSubtitle ? Math.round(parent.width * 0.48) : parent.width
				height: parent.height
				text: row.modelData.name || ""
				color: row.selected ? Colors.foreground : Qt.alpha(Colors.foreground, 0.86)
				verticalAlignment: Text.AlignVCenter
				elide: Text.ElideRight
				textFormat: Text.PlainText
				font.family: UiPrefs.font
				font.pixelSize: 13
				font.weight: row.selected ? Font.DemiBold : Font.Medium
			}

			Text {
				visible: row.hasSubtitle
				width: Math.max(0, parent.width - Math.round(parent.width * 0.48) - 16)
				height: parent.height
				text: row.modelData.subtitle || ""
				color: row.selected ? Qt.alpha(Colors.foreground, 0.68) : Qt.alpha(Colors.foreground, 0.44)
				horizontalAlignment: Text.AlignRight
				verticalAlignment: Text.AlignVCenter
				elide: Text.ElideRight
				textFormat: Text.PlainText
				font.family: UiPrefs.font
				font.pixelSize: 11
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
