import QtQuick
import "../../services"

// Four-column unicode symbol grid: hairline cells with a soft wash and bottom
// accent rail instead of harsh inverse white squares.
GridView {
	id: grid

	property var controller: null

	signal activated(var item)

	model: grid.controller ? grid.controller.results : []
	cellWidth: width / 4
	cellHeight: 68
	clip: true
	boundsBehavior: Flickable.StopAtBounds

	delegate: Item {
		id: symbolCell

		required property var modelData
		required property int index

		readonly property bool selected: grid.controller !== null && index === grid.controller.selected

		width: grid.cellWidth
		height: grid.cellHeight

		Rectangle {
			anchors.fill: parent
			color: symbolCell.selected
				? Qt.alpha(Colors.accent, 0.14)
				: (symbolMouse.containsMouse ? Qt.alpha(Colors.foreground, 0.06) : "transparent")
			border.width: 1
			border.color: Qt.alpha(Colors.foreground, 0.06)
		}

		Rectangle {
			anchors {
				left: parent.left
				right: parent.right
				bottom: parent.bottom
			}
			height: 2
			color: Colors.accent
			opacity: symbolCell.selected ? 1 : 0
		}

		Text {
			anchors.centerIn: parent
			text: symbolCell.modelData.glyph || ""
			color: symbolCell.selected ? Colors.accent : Colors.foreground
			font.family: Tui.font
			font.pixelSize: 28
		}

		MouseArea {
			id: symbolMouse

			anchors.fill: parent
			hoverEnabled: true
			cursorShape: Qt.PointingHandCursor
			onClicked: grid.activated(symbolCell.modelData)
		}
	}
}
