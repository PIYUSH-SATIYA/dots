import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Calm matte notification banners positioned cleanly beneath the bar.
PanelWindow {
	id: window

	visible: NotificationHub.toasts.length > 0 && !NotificationHub.centerOpen
	anchors {
		top: true
		right: true
	}
	margins {
		top: 10
		right: 10
	}
	implicitWidth: 380
	implicitHeight: toastColumn.implicitHeight + 8
	exclusiveZone: 0
	focusable: false
	color: "transparent"
	WlrLayershell.namespace: "quickshell-notifications"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

	Column {
		id: toastColumn

		anchors {
			left: parent.left
			right: parent.right
			top: parent.top
		}
		spacing: 8

		Repeater {
			model: NotificationHub.toasts

			delegate: NotificationCard {
				required property var modelData

				width: toastColumn.width
				entry: modelData
				popup: true
			}
		}
	}
}
