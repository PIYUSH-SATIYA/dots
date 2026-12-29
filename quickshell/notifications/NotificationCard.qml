import QtQuick
import Quickshell.Services.Notifications
import "../services"

// Border-free tonal notification card — calm matte surface, subtle urgency
// indicator, Inter typography, zero box-border clutter.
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

	implicitHeight: layout.implicitHeight + 24
	radius: 8
	color: root.popup
		? UiPrefs.surface
		: (cardMouse.containsMouse ? UiPrefs.surfaceHover : UiPrefs.surfaceRaised)

	Rectangle {
		anchors {
			left: parent.left
			top: parent.top
			bottom: parent.bottom
			topMargin: 10
			bottomMargin: 10
		}
		width: 2.5
		radius: 1.25
		color: root.railColor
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
			topMargin: 12
			leftMargin: 16
			rightMargin: 14
		}
		spacing: 5

		Row {
			width: parent.width
			spacing: 8

			Column {
				width: parent.width - 26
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
						color: root.critical ? Colors.error : Qt.alpha(Colors.foreground, 0.50)
						elide: Text.ElideRight
						textFormat: Text.PlainText
						font.family: UiPrefs.font
						font.pixelSize: 11
						font.weight: Font.Medium
						visible: text !== ""
					}

					Text {
						id: timestampLabel

						anchors {
							right: parent.right
							verticalCenter: parent.verticalCenter
						}
						text: root.receivedLabel
						color: Qt.alpha(Colors.foreground, 0.36)
						textFormat: Text.PlainText
						font.family: UiPrefs.font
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
					font.family: UiPrefs.displayFont
					font.pixelSize: 13
					font.weight: Font.DemiBold
				}

				Text {
					width: parent.width
					text: root.body
					color: Qt.alpha(Colors.foreground, 0.66)
					elide: Text.ElideRight
					maximumLineCount: 3
					wrapMode: Text.Wrap
					textFormat: Text.PlainText
					font.family: UiPrefs.font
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
					font.family: UiPrefs.font
					font.pixelSize: 15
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
					color: actionMouse.containsMouse
						? UiPrefs.surfaceSelected
						: Qt.alpha(Colors.foreground, 0.07)

					Text {
						id: actionLabel

						anchors.centerIn: parent
						text: actionButton.modelData.text || ""
						color: actionMouse.containsMouse ? Colors.accent : Colors.foreground
						textFormat: Text.PlainText
						font.family: UiPrefs.font
						font.pixelSize: 11
						font.weight: Font.Medium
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
