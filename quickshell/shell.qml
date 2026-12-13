//@ pragma UseQApplication

import Quickshell
import "bar"
import "notifications"
import "osd"
import "launcher"
import "power"
import "overview"

ShellRoot {
	Bar {}
	OsdWindow {}
	NotificationCenter {}
	Launcher {}
	PowerMenu {}
	Overview {}
}
