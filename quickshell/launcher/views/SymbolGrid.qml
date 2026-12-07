import QtQuick
import "../../services"

// Four-column unicode symbol picker used by the launcher's "symbols" mode.
GridView {
	id: grid

	property var items: []
	property int selectedIndex: 0

	signal activated(var item)

	model: grid.items
	cellWidth: width / 4
	cellHeight: 64
	clip: true
	boundsBehavior: Flickable.StopAtBounds

	onCountChanged: {
		if (grid.selectedIndex >= count)
			grid.selectedIndex = Math.max(0, count - 1)
	}

	delegate: Rectangle {
		id: symbolCell

		required property var modelData
		required property int index

		width: grid.cellWidth
		height: grid.cellHeight
		radius: 8
		color: index === grid.selectedIndex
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
