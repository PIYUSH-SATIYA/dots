import QtQuick
import "../../services"

// Four-column unicode symbol picker. The selected cell is inverse video; no
// grid lines or cell borders.
GridView {
	id: grid

	property var controller: null

	signal activated(var item)

	model: grid.controller ? grid.controller.results : []
	cellWidth: width / 4
	cellHeight: 68
	clip: true
	boundsBehavior: Flickable.StopAtBounds

	delegate: Rectangle {
		id: symbolCell

		required property var modelData
		required property int index

		readonly property bool selected: grid.controller !== null && index === grid.controller.selected

		width: grid.cellWidth
		height: grid.cellHeight
		radius: 0
		color: symbolCell.selected
			? Colors.foreground
			: (symbolMouse.containsMouse ? Qt.alpha(Colors.foreground, 0.08) : "transparent")

		Text {
			anchors.centerIn: parent
			text: symbolCell.modelData.glyph || ""
			color: symbolCell.selected ? Colors.background : Colors.foreground
			font.family: Tui.font
			font.pixelSize: 30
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
