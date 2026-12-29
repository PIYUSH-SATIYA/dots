import QtQuick
import "../../services"

// Wallpaper gallery: crisp uncaptioned two-column grid with thin accent bottom
// rail on selection and generous hairline spacing.
GridView {
	id: grid

	property var controller: null
	signal activated(var item)

	model: grid.controller && grid.controller.effectiveMode === "wallpapers"
		? grid.controller.results
		: []
	cellWidth: width / 2
	cellHeight: Math.round(cellWidth * 9 / 16) + 10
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
			anchors.margins: 6
			clip: true

			Image {
				anchors.fill: parent
				source: tile.modelData && tile.modelData.arg ? "file://" + tile.modelData.arg : ""
				fillMode: Image.PreserveAspectCrop
				asynchronous: true
				sourceSize.width: 600
				sourceSize.height: 338
				opacity: tile.selected || tile.hovered ? 1 : 0.82

				Behavior on opacity {
					NumberAnimation {
						duration: 120
						easing.type: Easing.OutCubic
					}
				}
			}

			Rectangle {
				anchors.fill: parent
				color: "transparent"
				border.width: 1
				border.color: tile.selected
					? Colors.accent
					: Qt.alpha(Colors.foreground, tile.hovered ? 0.25 : 0.10)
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
