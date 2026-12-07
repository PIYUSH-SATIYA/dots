import QtQuick
import "../../services"

// Four-column unicode symbol picker. Like ResultList, it reads results and
// selection straight from the controller.
GridView {
	id: grid

	property var controller: null

	signal activated(var item)

	model: grid.controller ? grid.controller.results : []
	cellWidth: width / 4
	cellHeight: 64
	clip: true
	boundsBehavior: Flickable.StopAtBounds

	delegate: Rectangle {
		id: symbolCell

		required property var modelData
		required property int index
		readonly property bool selected: grid.controller !== null && index === grid.controller.selected

		width: grid.cellWidth
		height: grid.cellHeight
		radius: 8
		color: selected
			? Qt.alpha(Colors.accent, 0.16)
			: (symbolMouse.containsMouse ? Qt.alpha(Colors.foreground, 0.07) : "transparent")

		Text {
			anchors.centerIn: parent
			text: symbolCell.modelData.glyph || ""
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
