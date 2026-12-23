import QtQuick
import Quickshell.Services.Notifications
import "../services"

Rectangle {
	id: root

	property var entry
	property bool popup: false

	// Live notifications keep their properties reactive (replaces_id updates).
	// Once a notification times out, the stored snapshot is rendered instead.
	readonly property var live: root.entry && !root.entry.expired ? root.entry.notification : null
	readonly property string appName: root.live ? (root.live.appName || "") : (root.entry ? root.entry.appName : "")
	readonly property string summary: root.live ? (root.live.summary || "") : (root.entry ? root.entry.summary : "")
	readonly property string body: root.live ? (root.live.body || "") : (root.entry ? root.entry.body : "")
	readonly property bool critical: root.live ? root.live.urgency === NotificationUrgency.Critical : (root.entry ? root.entry.critical : false)
	readonly property bool low: root.live ? root.live.urgency === NotificationUrgency.Low : (root.entry ? root.entry.low : false)
	readonly property var actions: root.live && root.live.actions ? root.live.actions : []
	readonly property string receivedLabel: root.entry && root.entry.receivedAt
		? Qt.formatDateTime(new Date(root.entry.receivedAt), "MMM d, HH:mm:ss")
		: ""

	implicitHeight: layout.implicitHeight + 20
	// Toasts are transient banners: square corners keep them out of the way.
	// Cards inside the notification centre stay rounded.
	radius: root.popup ? 0 : 12
	color: Qt.alpha(Colors.color0, 0.94)

	Rectangle {
		anchors {
			left: parent.left
			top: parent.top
			bottom: parent.bottom
		}

		width: 3
		radius: root.popup ? 0 : 1.5
		color: root.critical ? Colors.error : (root.low ? Colors.muted : Colors.accent)
	}

	MouseArea {
		anchors.fill: parent
		cursorShape: Qt.PointingHandCursor
		onClicked: {
			if (root.entry)
				NotificationHub.invokeDefault(root.entry.id)
		}
	}

	Column {
		id: layout

		anchors {
			left: parent.left
			right: parent.right
			top: parent.top
			margins: 12
			leftMargin: 16
		}

		spacing: 8

		Row {
			width: parent.width
			spacing: 10

			Column {
				width: parent.width - 30
				spacing: 2

				Item {
					width: parent.width
					height: Math.max(appNameLabel.implicitHeight, timestampLabel.visible ? timestampLabel.implicitHeight : 0)

					Text {
						id: appNameLabel

						anchors {
							left: parent.left
							right: timestampLabel.visible ? timestampLabel.left : parent.right
							rightMargin: timestampLabel.visible ? 8 : 0
							verticalCenter: parent.verticalCenter
						}
						text: root.appName
						color: Colors.muted
						elide: Text.ElideRight
						textFormat: Text.PlainText
						font.family: "CaskaydiaCove Nerd Font Propo"
						font.pixelSize: 11
						font.weight: Font.DemiBold
						visible: text !== ""
					}

					Text {
						id: timestampLabel

						anchors {
							right: parent.right
							verticalCenter: parent.verticalCenter
						}
						text: root.receivedLabel
						color: Colors.muted
						opacity: 0.8
						textFormat: Text.PlainText
						font.family: "CaskaydiaCove Nerd Font Propo"
						font.pixelSize: 10
						visible: !root.popup && text !== ""
					}
				}

				Text {
					width: parent.width
					text: root.summary
					color: Colors.foreground
					elide: Text.ElideRight
					textFormat: Text.PlainText
					maximumLineCount: 2
					wrapMode: Text.Wrap
					font.family: "CaskaydiaCove Nerd Font Propo"
					font.pixelSize: 13
					font.weight: Font.DemiBold
				}

				Text {
					width: parent.width
					text: root.body
					color: Colors.foreground
					opacity: 0.75
					elide: Text.ElideRight
					maximumLineCount: 3
					wrapMode: Text.Wrap
					textFormat: Text.PlainText
					font.family: "CaskaydiaCove Nerd Font Propo"
					font.pixelSize: 12
					visible: text !== ""
				}
			}

			Item {
				width: 20
				height: 20

				Text {
					anchors.centerIn: parent
					text: "󰅖"
					color: closeMouse.containsMouse ? Colors.error : Colors.muted
					font.family: "CaskaydiaCove Nerd Font Propo"
					font.pixelSize: 14
				}

				MouseArea {
					id: closeMouse

					anchors.fill: parent
					cursorShape: Qt.PointingHandCursor
					hoverEnabled: true
					onClicked: {
						if (root.entry)
							NotificationHub.dismissEntry(root.entry.id)
					}
				}
			}
		}

		Flow {
			width: parent.width
			spacing: 6
			visible: root.live !== null && root.actions.length > 0

			Repeater {
				model: root.actions

				delegate: Rectangle {
					id: actionButton

					required property var modelData
					required property int index

					width: actionLabel.implicitWidth + 16
					height: 24
					radius: 6
					color: actionMouse.containsMouse ? Qt.alpha(Colors.accent, 0.2) : Qt.alpha(Colors.foreground, 0.08)

					Text {
						id: actionLabel

						anchors.centerIn: parent
						text: actionButton.modelData.text
						color: Colors.foreground
						textFormat: Text.PlainText
						font.family: "CaskaydiaCove Nerd Font Propo"
						font.pixelSize: 11
						font.weight: Font.DemiBold
					}

					MouseArea {
						id: actionMouse

						anchors.fill: parent
						cursorShape: Qt.PointingHandCursor
						hoverEnabled: true
						onClicked: {
							if (root.entry)
								NotificationHub.invokeAction(root.entry.id, actionButton.index)
						}
					}
				}
			}
		}
	}

	Timer {
		interval: root.popup && root.live ? NotificationHub.toastTimeout(root.live) : 0
		running: root.popup && interval > 0
		onTriggered: {
			if (root.entry)
				NotificationHub.expireEntry(root.entry.id)
		}
	}
}
