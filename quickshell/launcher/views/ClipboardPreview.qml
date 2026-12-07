import QtQuick
import "../../services"

// Clipboard detail pane for the launcher: decoded text or image preview plus
// transient notices (delete/clear feedback). No frame or header, so the pane
// spends its space on the content.
Rectangle {
	id: pane

	property var item: null
	property string previewText: ""
	property string imageSource: ""
	property string notice: ""

	readonly property bool imageSelected: item !== null && item.image === true

	radius: 0
	color: "transparent"

	Flickable {
		visible: !pane.imageSelected
		anchors.fill: parent
		anchors.leftMargin: 12
		anchors.rightMargin: 4
		anchors.topMargin: 2
		anchors.bottomMargin: 12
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
			color: Colors.foreground
			wrapMode: Text.Wrap
			textFormat: Text.PlainText
			font.family: Tui.font
			font.pixelSize: 12
		}
	}

	Image {
		visible: pane.imageSelected && pane.imageSource !== ""
		anchors.fill: parent
		anchors.margins: 12
		source: pane.imageSource
		fillMode: Image.PreserveAspectFit
		asynchronous: true
		cache: false
	}

	Text {
		visible: pane.imageSelected && pane.imageSource === ""
		anchors.centerIn: parent
		text: "loading image..."
		color: Colors.muted
		font.family: Tui.font
		font.pixelSize: 12
	}

	Rectangle {
		visible: pane.notice !== ""
		anchors {
			bottom: parent.bottom
			horizontalCenter: parent.horizontalCenter
			bottomMargin: 10
		}
		width: Math.min(parent.width - 24, noticeText.implicitWidth + 20)
		height: 24
		radius: 0
		color: Qt.alpha(Colors.background, 0.96)

		Text {
			id: noticeText

			anchors.centerIn: parent
			text: pane.notice
			color: Colors.accent
			font.family: Tui.font
			font.pixelSize: 11
		}
	}
}
