import QtQuick
import "../services"

Item {
	id: root

	property alias text: label.text
	property color color: Colors.foreground
	property int fontSize: 15
	property int horizontalPadding: 8
	property real letterSpacing: 0

	implicitWidth: label.implicitWidth + root.horizontalPadding * 2
	implicitHeight: 28

	Text {
		id: label

		anchors.centerIn: parent
		color: root.color
		font.family: "CaskaydiaCove Nerd Font Propo"
		font.pixelSize: root.fontSize
		font.weight: Font.DemiBold
		font.letterSpacing: root.letterSpacing
	}
}
