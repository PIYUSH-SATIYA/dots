import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Top-right stack of transient banners. Lives next to NotificationCenter but
// in its own file so the center panel and the toast surface can be read and
// changed independently.
PanelWindow {
	id: window

	visible: NotificationHub.toasts.length > 0 && !NotificationHub.centerOpen
	anchors {
		top: true
		right: true
	}
	margins {
		top: 36
		right: 8
	}
	implicitWidth: 400
	implicitHeight: toastColumn.implicitHeight + 16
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
				notification: modelData
				popup: true
			}
		}
	}
}
