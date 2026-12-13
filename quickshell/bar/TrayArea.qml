import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

Item {
	id: root

	property var window: null
	readonly property var items: SystemTray.items.values

	implicitWidth: row.implicitWidth + 24
	implicitHeight: 28
	visible: root.items.length > 0

	function openMenu(item, icon) {
		if (!root.window || !item.hasMenu)
			return

		// Display() takes coordinates relative to the bar window. Drop the menu
		// from the bottom edge of the icon so it does not cover the bar.
		const position = icon.mapToItem(null, 0, icon.height)
		item.display(root.window, position.x, position.y)
	}

	Row {
		id: row

		anchors.centerIn: parent
		spacing: 10

		Repeater {
			model: root.items

			delegate: IconImage {
				id: trayIcon

				required property var modelData

				implicitSize: 13
				source: modelData.icon
				opacity: modelData.status === Status.NeedsAttention ? 1 : (trayMouse.containsMouse ? 1 : 0.85)

				MouseArea {
					id: trayMouse

					anchors.fill: parent
					acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
					cursorShape: Qt.PointingHandCursor
					hoverEnabled: true
					onClicked: (mouse) => {
						const item = trayIcon.modelData

						if (mouse.button === Qt.LeftButton) {
							// Items that only offer a menu have no useful
							// activation action, so open the menu instead.
							if (item.onlyMenu && item.hasMenu)
								root.openMenu(item, trayIcon)
							else
								item.activate()
						} else if (mouse.button === Qt.RightButton) {
							if (item.hasMenu)
								root.openMenu(item, trayIcon)
							else
								item.secondaryActivate()
						} else {
							item.secondaryActivate()
						}
					}
					onWheel: (wheel) => {
						return trayIcon.modelData.scroll(wheel.angleDelta.y, false)
					}
				}

			}

		}

	}

}
