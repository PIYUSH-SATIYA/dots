import QtQuick
import Quickshell.Services.Notifications
import "../services"

// Editorial notification entry: inside the sidecar it renders as a flat
// hairline row with a 2px left urgency rail; as a toast popup it adds a frosted
// surface and crisp outer hairline.
Rectangle {
	id: root

	property var entry
	property bool popup: false

	readonly property var live: root.entry && !root.entry.expired ? root.entry.notification : null
	readonly property string appName: root.live ? (root.live.appName || "") : (root.entry ? root.entry.appName : "")
	readonly property string summary: root.live ? (root.live.summary || "") : (root.entry ? root.entry.summary : "")
	readonly property string body: root.live ? (root.live.body || "") : (root.entry ? root.entry.body : "")
	readonly property bool critical: root.live ? root.live.urgency === NotificationUrgency.Critical : (root.entry ? root.entry.critical : false)
	readonly property bool low: root.live ? root.live.urgency === NotificationUrgency.Low : (root.entry ? root.entry.low : false)
	readonly property var actions: root.live && root.live.actions ? root.live.actions : []
	readonly property string receivedLabel: root.entry && root.entry.receivedAt
		? Qt.formatDateTime(new Date(root.entry.receivedAt), "HH:mm")
		: ""
	readonly property color railColor: root.critical ? Colors.error : (root.low ? Colors.muted : Colors.accent)

	implicitHeight: layout.implicitHeight + 28
	radius: 0
	color: root.popup
		? Qt.alpha(Colors.color0, 0.72)
		: (cardMouse.containsMouse ? Qt.alpha(Colors.foreground, 0.04) : "transparent")
	border.width: root.popup ? 1 : 0
	border.color: Qt.alpha(Colors.foreground, 0.14)

	Rectangle {
		anchors {
			left: parent.left
			top: parent.top
			bottom: parent.bottom
		}
		width: 2
		color: root.railColor
	}

	Rectangle {
		visible: !root.popup
		anchors {
			left: parent.left
			right: parent.right
			bottom: parent.bottom
		}
		height: 1
		color: Qt.alpha(Colors.foreground, 0.08)
	}

	MouseArea {
		id: cardMouse

		anchors.fill: parent
		hoverEnabled: true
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
			topMargin: 14
			leftMargin: 22
			rightMargin: 18
		}
		spacing: 6

		Row {
			width: parent.width
			spacing: 10

			Column {
				width: parent.width - 28
				spacing: 3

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
						text: root.appName.toUpperCase()
						color: root.critical ? Colors.error : Qt.alpha(Colors.foreground, 0.44)
						elide: Text.ElideRight
						textFormat: Text.PlainText
						font.family: "CaskaydiaCove Nerd Font Mono"
						font.pixelSize: 9
						font.weight: Font.DemiBold
						font.letterSpacing: 1.2
						visible: text !== ""
					}

					Text {
						id: timestampLabel

						anchors {
							right: parent.right
							verticalCenter: parent.verticalCenter
						}
						text: root.receivedLabel
						color: Qt.alpha(Colors.foreground, 0.34)
						textFormat: Text.PlainText
						font.family: "CaskaydiaCove Nerd Font Mono"
						font.pixelSize: 9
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
					color: Qt.alpha(Colors.foreground, 0.64)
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
				width: 18
				height: 18

				Text {
					anchors.centerIn: parent
					text: "×"
					color: closeMouse.containsMouse ? Colors.error : Qt.alpha(Colors.foreground, 0.38)
					font.family: "CaskaydiaCove Nerd Font Mono"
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
			spacing: 8
			visible: root.live !== null && root.actions.length > 0

			Repeater {
				model: root.actions

				delegate: Rectangle {
					id: actionButton

					required property var modelData
					required property int index

					width: actionLabel.implicitWidth + 16
					height: 22
					color: actionMouse.containsMouse ? Qt.alpha(Colors.accent, 0.16) : "transparent"
					border.width: 1
					border.color: actionMouse.containsMouse ? Colors.accent : Qt.alpha(Colors.foreground, 0.18)

					Text {
						id: actionLabel

						anchors.centerIn: parent
						text: String(actionButton.modelData.text || "").toUpperCase()
						color: actionMouse.containsMouse ? Colors.accent : Colors.foreground
						textFormat: Text.PlainText
						font.family: "CaskaydiaCove Nerd Font Mono"
						font.pixelSize: 9
						font.weight: Font.DemiBold
						font.letterSpacing: 0.8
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
