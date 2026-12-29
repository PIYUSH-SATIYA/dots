import QtQuick
import "../../services"

// Border-free four-column symbol grid using soft tonal selection.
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
			anchors.margins: 4
			radius: 8
			color: symbolCell.selected
				? UiPrefs.surfaceSelected
				: (symbolMouse.containsMouse ? UiPrefs.surfaceHover : "transparent")
		}

		Text {
			anchors.centerIn: parent
			text: symbolCell.modelData.glyph || ""
			color: symbolCell.selected ? Colors.accent : Colors.foreground
			font.family: symbolCell.modelData && symbolCell.modelData.isEmoji ? "Noto Color Emoji" : UiPrefs.iconFont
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
