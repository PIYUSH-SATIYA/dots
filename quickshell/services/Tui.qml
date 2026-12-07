pragma Singleton

import QtQuick
import Quickshell

// Design tokens for the terminal-styled surfaces (launcher and power menu).
// The bar keeps the old widget look; these values are only for the TUI chrome.
Singleton {
	id: root

	readonly property string font: "JetBrainsMono Nerd Font"
	readonly property int rowHeight: 34
}
