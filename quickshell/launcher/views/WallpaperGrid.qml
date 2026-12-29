import QtQuick
import "../../services"

// Fast, border-free wallpaper grid: modest sourceSize + cached thumbnails keep
// opening and scrolling smooth with minimal RAM/GPU overhead.
GridView {
	id: grid

	property var controller: null
	signal activated(var item)

	model: grid.controller && grid.controller.effectiveMode === "wallpapers"
		? grid.controller.results
		: []
	cellWidth: width / 2
	cellHeight: Math.round(cellWidth * 9 / 16) + 12
	clip: true
	cacheBuffer: 0
	interactive: true
	boundsBehavior: Flickable.StopAtBounds

	delegate: Item {
		id: tile

		required property var modelData
		required property int index

		readonly property bool selected: grid.controller !== null && index === grid.controller.selected
		readonly property bool hovered: tileMouse.containsMouse

		width: grid.cellWidth
		height: grid.cellHeight

		Rectangle {
			anchors.fill: parent
			anchors.margins: 6
			radius: 8
			color: tile.selected ? UiPrefs.surfaceSelected : UiPrefs.surfaceRaised
			clip: true

			Image {
				anchors.fill: parent
				anchors.margins: tile.selected ? 2 : 0
				source: grid.controller && grid.controller.effectiveMode === "wallpapers" && tile.modelData && tile.modelData.arg && String(tile.modelData.arg).startsWith("/")
					? "file://" + tile.modelData.arg
					: ""
				fillMode: Image.PreserveAspectCrop
				asynchronous: true
				cache: true
				sourceSize.width: 440
				sourceSize.height: 248
				opacity: tile.selected || tile.hovered ? 1 : 0.86
			}
		}

		Rectangle {
			anchors {
				bottom: parent.bottom
				horizontalCenter: parent.horizontalCenter
				bottomMargin: 10
			}
			width: tile.selected ? 36 : 0
			height: 2
			radius: 1
			color: Colors.accent
		}

		MouseArea {
			id: tileMouse

			anchors.fill: parent
			hoverEnabled: true
			cursorShape: Qt.PointingHandCursor
			onClicked: grid.activated(tile.modelData)
		}
	}
}
