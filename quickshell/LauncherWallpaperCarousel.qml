import QtQuick
import Quickshell.Widgets

// Horizontal snap carousel for the launcher's "wallpapers" mode. The
// controller is the launcher root: keyboard handling delegates navigation so
// selection state stays in one place.
ListView {
	id: carousel

	property var items: []
	property int selectedIndex: 0
	property var controller: null

	readonly property real pageWidth: Math.round(width * 0.82)

	signal activated(var item)

	model: carousel.items
	orientation: ListView.Horizontal
	spacing: 18
	clip: true
	interactive: false
	keyNavigationEnabled: false
	snapMode: ListView.SnapToItem
	highlightRangeMode: ListView.StrictlyEnforceRange
	preferredHighlightBegin: Math.round((width - pageWidth) / 2)
	preferredHighlightEnd: Math.round((width + pageWidth) / 2)
	highlightMoveDuration: 220
	cacheBuffer: 800

	onCountChanged: {
		if (carousel.controller && carousel.selectedIndex >= count)
			carousel.controller.selected = Math.max(0, count - 1)
	}

	Keys.onPressed: (event) => {
		if (!carousel.controller)
			return

		if (event.key === Qt.Key_Escape) {
			carousel.controller.close()
			event.accepted = true
		} else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
			carousel.controller.toggleWallpaperScope()
			event.accepted = true
		} else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
			carousel.controller.moveSelection(-1)
			event.accepted = true
		} else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
			carousel.controller.moveSelection(1)
			event.accepted = true
		} else if (event.key === Qt.Key_PageUp) {
			carousel.controller.moveSelection(-5)
			event.accepted = true
		} else if (event.key === Qt.Key_PageDown) {
			carousel.controller.moveSelection(5)
			event.accepted = true
		} else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
			carousel.controller.activateSelected()
			event.accepted = true
		}
	}

	delegate: Item {
		id: wallpaperCell

		required property var modelData
		required property int index

		width: carousel.pageWidth
		height: carousel.height

		ClippingRectangle {
			id: wallpaperFrame

			anchors.centerIn: parent
			width: parent.width
			height: Math.min(parent.height, Math.round(width * 9 / 16))
			radius: 12
			color: "transparent"

			Image {
				anchors.fill: parent
				source: wallpaperCell.modelData && wallpaperCell.modelData.arg
					? "file://" + wallpaperCell.modelData.arg
					: ""
				fillMode: Image.PreserveAspectCrop
				asynchronous: true
				sourceSize.width: 1200
				sourceSize.height: 675
			}
		}

		MouseArea {
			anchors.fill: wallpaperFrame
			cursorShape: Qt.PointingHandCursor
			onClicked: {
				if (wallpaperCell.index === carousel.selectedIndex)
					carousel.activated(wallpaperCell.modelData)
				else if (carousel.controller)
					carousel.controller.selected = wallpaperCell.index
			}
		}
	}
}
