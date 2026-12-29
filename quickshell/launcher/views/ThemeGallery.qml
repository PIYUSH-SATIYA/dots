import QtQuick
import "../../services"

// Fast, border-free theme gallery: cached preview art above a clean tonal
// caption strip. No borders, no heavy gradients, smooth scrolling.
GridView {
	id: gallery

	property var controller: null

	signal activated(var item)

	model: gallery.controller ? gallery.controller.results : []
	cellWidth: width / 2
	cellHeight: 132
	clip: true
	cacheBuffer: 0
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
			radius: 8
			color: tile.selected
				? UiPrefs.surfaceSelected
				: (tile.hovered ? UiPrefs.surfaceHover : UiPrefs.surfaceRaised)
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
				cache: true
				sourceSize.width: 380
				sourceSize.height: 110
				opacity: tile.selected || tile.hovered ? 1 : 0.88
			}

			Item {
				id: caption

				anchors {
					left: parent.left
					right: parent.right
					bottom: parent.bottom
				}
				height: 36

				Text {
					anchors {
						left: parent.left
						right: statusTag.left
						leftMargin: 12
						rightMargin: 8
						verticalCenter: parent.verticalCenter
					}
					text: tile.modelData.name || "Theme"
					color: tile.selected ? Colors.foreground : Qt.alpha(Colors.foreground, 0.86)
					elide: Text.ElideRight
					font.family: UiPrefs.displayFont
					font.pixelSize: 13
					font.weight: tile.selected ? Font.DemiBold : Font.Medium
				}

				Text {
					id: statusTag

					anchors {
						right: parent.right
						rightMargin: 12
						verticalCenter: parent.verticalCenter
					}
					text: tile.current ? "Active" : (tile.modelData.subtitle || "")
					color: tile.current ? Colors.accent : Qt.alpha(Colors.foreground, 0.44)
					font.family: UiPrefs.font
					font.pixelSize: 11
					font.weight: tile.current ? Font.DemiBold : Font.Normal
				}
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
