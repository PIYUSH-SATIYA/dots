import QtQuick
import "../../services"

// Editorial clipboard preview pane: quiet micro-label above decoded text or
// image preview, plus an inline notice line.
Item {
	id: pane

	property var item: null
	property string previewText: ""
	property string imageSource: ""
	property string notice: ""

	readonly property bool imageSelected: item !== null && item.image === true

	Text {
		id: label

		x: 24
		y: 16
		text: pane.imageSelected ? "IMAGE PREVIEW" : "PREVIEW"
		color: Qt.alpha(Colors.foreground, 0.44)
		font.family: "CaskaydiaCove Nerd Font Mono"
		font.pixelSize: 10
		font.weight: Font.DemiBold
		font.letterSpacing: 1.8
	}

	Flickable {
		visible: !pane.imageSelected
		anchors {
			left: parent.left
			right: parent.right
			top: label.bottom
			bottom: parent.bottom
			leftMargin: 24
			rightMargin: 24
			topMargin: 12
			bottomMargin: 20
		}
		contentWidth: width
		contentHeight: previewText.implicitHeight
		clip: true
		boundsBehavior: Flickable.StopAtBounds

		Text {
			id: previewText

			width: parent.width
			text: pane.item
				? (pane.item.binary
					? "[binary clipboard entry]"
					: (pane.previewText || pane.item.preview || pane.item.name || ""))
				: ""
			color: Qt.alpha(Colors.foreground, 0.88)
			wrapMode: Text.Wrap
			textFormat: Text.PlainText
			font.family: "CaskaydiaCove Nerd Font Mono"
			font.pixelSize: 12
			lineHeight: 1.35
		}
	}

	Image {
		visible: pane.imageSelected && pane.imageSource !== ""
		anchors {
			left: parent.left
			right: parent.right
			top: label.bottom
			bottom: parent.bottom
			margins: 24
			topMargin: 14
		}
		source: pane.imageSource
		fillMode: Image.PreserveAspectFit
		asynchronous: true
		cache: false
	}

	Text {
		visible: pane.imageSelected && pane.imageSource === ""
		anchors.centerIn: parent
		text: "loading image…"
		color: Qt.alpha(Colors.foreground, 0.46)
		font.family: "CaskaydiaCove Nerd Font Mono"
		font.pixelSize: 11
	}

	Rectangle {
		visible: pane.notice !== ""
		anchors {
			bottom: parent.bottom
			horizontalCenter: parent.horizontalCenter
			bottomMargin: 16
		}
		width: Math.min(parent.width - 32, noticeText.implicitWidth + 24)
		height: 26
		color: Qt.alpha(Colors.color0, 0.88)
		border.width: 1
		border.color: Qt.alpha(Colors.accent, 0.45)

		Text {
			id: noticeText

			anchors.centerIn: parent
			text: pane.notice
			color: Colors.accent
			font.family: "CaskaydiaCove Nerd Font Mono"
			font.pixelSize: 10
			font.weight: Font.DemiBold
			font.letterSpacing: 0.4
		}
	}
}
