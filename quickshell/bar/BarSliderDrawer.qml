import QtQuick
import "../common"
import "../services"

Item {
	id: root

	property string iconText: ""
	property color iconColor: Colors.foreground
	property int fontSize: 14
	property bool divider: true
	property real value: 0
	property real from: 0
	property real to: 100
	property bool displayPercent: true
	property bool wheelEnabled: true
	property int wheelStep: 2
	property bool opened: false

	readonly property int drawerWidth: displayPercent ? 82 : 58
	readonly property int drawerGap: 4
	readonly property int iconWidth: icon.implicitWidth

	signal iconClicked(int button)
	signal wheeled(int delta)
	signal valueMoved(real value)
	signal valueCommitted(real value)

	function handleWheel(wheel) {
		if (!root.wheelEnabled || wheel.angleDelta.y === 0)
			return

		root.wheeled(wheel.angleDelta.y)
		wheel.accepted = true
	}

	implicitWidth: Math.ceil(iconWidth + (root.opened ? root.drawerWidth + root.drawerGap : 0))
	implicitHeight: 28
	width: implicitWidth
	clip: true

	Behavior on width {
		NumberAnimation {
			duration: 150
			easing.type: Easing.OutCubic
		}
	}

	MouseArea {
		anchors.fill: parent
		acceptedButtons: Qt.NoButton
		hoverEnabled: true
		onWheel: (wheel) => root.handleWheel(wheel)
	}

	HoverHandler {
		id: hover

		onHoveredChanged: {
			if (hovered) {
				closeTimer.stop()
				root.opened = true
			} else {
				closeTimer.restart()
			}
		}
	}

	Timer {
		id: closeTimer

		interval: 180
		onTriggered: root.opened = false
	}

	Timer {
		id: moveTimer

		property real pendingValue: root.value

		interval: 80
		onTriggered: root.valueMoved(pendingValue)
	}

	BarChunk {
		id: icon

		anchors {
			right: parent.right
			verticalCenter: parent.verticalCenter
		}

		height: parent.height
		text: root.iconText
		color: root.iconColor
		fontSize: root.fontSize
		divider: false

		MouseArea {
			anchors.fill: parent
			cursorShape: Qt.PointingHandCursor
			acceptedButtons: Qt.LeftButton | Qt.RightButton
			hoverEnabled: true
			onClicked: (mouse) => root.iconClicked(mouse.button)
			onWheel: (wheel) => root.handleWheel(wheel)
		}
	}

	Rectangle {
		anchors {
			right: parent.right
			verticalCenter: parent.verticalCenter
		}

		width: 1
		height: 14
		color: Colors.separator
		visible: root.divider
	}

	Rectangle {
		id: drawer

		anchors {
			right: icon.left
			rightMargin: root.drawerGap
			verticalCenter: parent.verticalCenter
		}

		width: root.drawerWidth
		height: 16
		radius: 4
		color: Qt.alpha(Colors.foreground, 0.06)

		Row {
			anchors {
				fill: parent
				leftMargin: 4
				rightMargin: 4
			}
			spacing: 3

			ControlSlider {
				id: slider

				width: parent.width - (root.displayPercent ? 23 : 0)
				height: 12
				anchors.verticalCenter: parent.verticalCenter
				from: root.from
				to: root.to
				value: root.value
				onMoved: (value) => {
					moveTimer.pendingValue = value
					moveTimer.restart()
				}
				onReleased: (value) => {
					moveTimer.stop()
					root.valueCommitted(value)
				}
			}

			Text {
				width: 20
				visible: root.displayPercent
				anchors.verticalCenter: parent.verticalCenter
				text: Math.round(slider.displayValue) + "%"
				color: Colors.foreground
				horizontalAlignment: Text.AlignRight
				font.family: "Inter"
				font.pixelSize: 8
				font.weight: Font.DemiBold
			}
		}

		MouseArea {
			anchors.fill: parent
			acceptedButtons: Qt.NoButton
			hoverEnabled: true
			cursorShape: Qt.PointingHandCursor
			onWheel: (wheel) => root.handleWheel(wheel)
		}
	}
}
