import QtQuick
import "../../services"

// Editorial theme gallery: flat preview strip above a crisp caption band —
// no heavy gradient mud over the artwork.
GridView {
	id: gallery

	property var controller: null

	signal activated(var item)

	model: gallery.controller ? gallery.controller.results : []
	cellWidth: width / 2
	cellHeight: 132
	clip: true
	interactive: true
	boundsBehavior: Flickable.StopAtBounds

	delegate: Item {
		id: tile

		required property var modelData
		required property int index

		readonly property bool selected: gallery.controller !== null && index === gallery.controller.selected
		readonly property bool current: !!modelData.current
		readonly property bool hovered: tileMouse.containsMouse

		width: gallery.cellWidth
		height: gallery.cellHeight

		Rectangle {
			anchors.fill: parent
			anchors.margins: 6
			color: Qt.alpha(Colors.color0, 0.45)
			border.width: 1
			border.color: tile.selected
				? Colors.accent
				: Qt.alpha(Colors.foreground, tile.hovered ? 0.22 : 0.10)
			clip: true

			Image {
				id: wallpaper

				anchors {
					top: parent.top
					left: parent.left
					right: parent.right
					bottom: caption.top
				}
				source: gallery.controller && gallery.controller.effectiveMode === "themes" && tile.modelData.preview
					? "file://" + tile.modelData.preview
					: ""
				fillMode: Image.PreserveAspectCrop
				asynchronous: true
				sourceSize.width: 420
				sourceSize.height: 110
				opacity: tile.selected || tile.hovered ? 1 : 0.85
			}

			Item {
				id: caption

				anchors {
					left: parent.left
					right: parent.right
					bottom: parent.bottom
				}
				height: 36

				Rectangle {
					anchors.top: parent.top
					anchors.left: parent.left
					anchors.right: parent.right
					height: 1
					color: Qt.alpha(Colors.foreground, 0.08)
				}

				Text {
					anchors {
						left: parent.left
						right: statusTag.left
						leftMargin: 10
						rightMargin: 8
						verticalCenter: parent.verticalCenter
					}
					text: tile.modelData.name || "Theme"
					color: tile.selected ? Colors.foreground : Qt.alpha(Colors.foreground, 0.82)
					elide: Text.ElideRight
					font.family: "CaskaydiaCove Nerd Font Propo"
					font.pixelSize: 13
					font.weight: tile.selected ? Font.Bold : Font.Medium
				}

				Text {
					id: statusTag

					anchors {
						right: parent.right
						rightMargin: 10
						verticalCenter: parent.verticalCenter
					}
					text: tile.current ? "ACTIVE" : (tile.modelData.subtitle ? String(tile.modelData.subtitle).toUpperCase() : "SAMPLE")
					color: tile.current ? Colors.accent : Qt.alpha(Colors.foreground, 0.42)
					font.family: "CaskaydiaCove Nerd Font Mono"
					font.pixelSize: 9
					font.weight: Font.DemiBold
					font.letterSpacing: 1.0
				}
			}

			Rectangle {
				anchors {
					left: parent.left
					right: parent.right
					bottom: parent.bottom
				}
				height: tile.selected ? 2 : 0
				color: Colors.accent
			}
		}

		MouseArea {
			id: tileMouse

			anchors.fill: parent
			hoverEnabled: true
			cursorShape: Qt.PointingHandCursor
			onClicked: gallery.activated(tile.modelData)
		}
	}
}
