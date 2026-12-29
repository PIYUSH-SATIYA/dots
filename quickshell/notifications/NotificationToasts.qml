import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Sharp flat frosted notification banners stacked top-right beneath the bar.
PanelWindow {
	id: window

	visible: NotificationHub.toasts.length > 0 && !NotificationHub.centerOpen
	anchors {
		top: true
		right: true
	}
	margins {
		top: 38
		right: 12
	}
	implicitWidth: 384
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
		spacing: 6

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
