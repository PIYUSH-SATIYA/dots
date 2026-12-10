import QtQuick
import "../../services"

// Full wallpapers as a two-column grid. Keep the art uncaptioned; selection
// is shown with the same thin accent mark used by the theme gallery.
GridView {
	id: grid

	property var controller: null
	signal activated(var item)

	model: grid.controller && grid.controller.effectiveMode === "wallpapers"
		? grid.controller.results
		: []
	cellWidth: width / 2
	cellHeight: Math.round(cellWidth * 9 / 16) + 8
	clip: true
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

		Item {
			anchors.fill: parent
			anchors.margins: 4
			clip: true

			Image {
				anchors.fill: parent
				source: tile.modelData && tile.modelData.arg ? "file://" + tile.modelData.arg : ""
				fillMode: Image.PreserveAspectCrop
				asynchronous: true
				sourceSize.width: 600
				sourceSize.height: 338
				scale: tile.hovered ? 1.025 : 1

				Behavior on scale {
					NumberAnimation {
						duration: 140
						easing.type: Easing.OutCubic
					}
				}
			}

			Rectangle {
				anchors.fill: parent
				color: Qt.alpha("black", tile.selected ? 0.10 : 0)
			}

			Rectangle {
				anchors.left: parent.left
				anchors.right: parent.right
				anchors.bottom: parent.bottom
				height: tile.selected ? 2 : 0
				color: Colors.accent
			}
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
