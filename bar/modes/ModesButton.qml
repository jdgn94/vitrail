import QtQuick
import ".."
import "modes_ui.js" as ModesUI

// The System Modes bar element: shows the active mode's icon (or bolt when
// automatic idle), lights up while a mode is active, opens the modes popup on
// click, and clears a manual override on right click.
BarElementBase {
    id: root

    property var activeMode: null
    property string reason: "none"
    property string manualId: ""

    signal clearRequested()

    showMode: "always"
    active: root.activeMode !== null
    highlighted: root.active
    icon: ModesUI.iconOf(root.activeMode)
    tone: root.active ? "primary" : "secondary"
    tooltip: ModesUI.tooltipTitle(root.activeMode, root.t)
    tooltipDetail: ModesUI.tooltipDetail(root.activeMode, root.reason, root.t)

    onRightClicked: if (root.manualId !== "") root.clearRequested()
}
