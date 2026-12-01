import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// SSH password box, run by askpass.sh as its own little Quickshell program
// (qs -p askpass.qml).  It shows one prompt, writes the answer to the file in
// ASKPASS_OUT ("ok\n<password>" or "cancel") and quits.
//
// A plain dark box with one lighter field; ssh's question is the placeholder.
// Enter answers, Escape cancels.  Colours: Tokyo Night, change them below.
ShellRoot {
    id: root

    // ---- colours and font ----
    // askpass.sh passes the Omarchy theme's colours (ASKPASS_*); these Tokyo
    // Night ones are used when there is no theme
    readonly property color boxColor: Quickshell.env("ASKPASS_BOX") || "#16161e"
    readonly property color fieldColor: Quickshell.env("ASKPASS_FIELD") || "#292e42"
    readonly property color textColor: Quickshell.env("ASKPASS_TEXT") || "#c0caf5"
    readonly property color dimColor: Quickshell.env("ASKPASS_DIM") || "#565f89"
    readonly property color alertColor: Quickshell.env("ASKPASS_ALERT") || "#f7768e"
    readonly property string fontFamily: "JetBrainsMono Nerd Font"

    readonly property string prompt: Quickshell.env("ASKPASS_PROMPT") || "Passphrase:"
    // ssh's SSH_ASKPASS_PROMPT: "" password, "confirm" yes/no, "none" message
    readonly property string kind: Quickshell.env("ASKPASS_KIND") || ""
    readonly property bool secret: kind === ""
    readonly property bool wrong: /^bad passphrase/i.test(prompt.trim())
    property bool answered: false

    // "Enter passphrase for key '/home/u/.ssh/id_ed25519': " -> "Passphrase for id_ed25519"
    function shortPrompt(p) {
        p = (p || "").trim()
        if (/^bad passphrase/i.test(p))
            return "Wrong passphrase, try again"
        // a new host: "The authenticity of host 'h (1.2.3.4)' can't be established. ... (yes/no/[fingerprint])?"
        const host = p.match(/authenticity of host '([^' ]+)/i)
        if (host) {
            const fp = p.match(/(\S+) key fingerprint is:? (\S+)/i)
            return "Trust new host " + host[1] + "?" + (fp ? "\n" + fp[1] + " " + fp[2] : "")
        }
        const key = p.match(/passphrase for (?:key )?'?([^':]+)'?:?$/i)
        if (key)
            return "Passphrase for " + key[1].split("/").pop()
        return p.replace(/:$/, "").split(Quickshell.env("HOME") + "/").join("~/")
    }

    function reply(ok) {
        if (answered)
            return
        answered = true
        writer.data = ok ? "ok\n" + input.text : "cancel"
        writer.running = true
    }

    // the answer goes through stdin, so the password never shows up in a
    // command line; the file is only readable by you (umask 077)
    Process {
        id: writer
        property string data
        command: ["sh", "-c", "umask 077; cat > \"$1\"", "sh", Quickshell.env("ASKPASS_OUT")]
        stdinEnabled: true
        onStarted: {
            write(data)
            stdinEnabled = false
        }
        onExited: Qt.quit()
    }

    PanelWindow {
        id: win

        // no anchors: a box-sized surface in the middle of the screen
        implicitWidth: 440
        implicitHeight: card.height
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "askpass"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle {
            id: card

            width: parent.width
            height: field.height + 44
            radius: 5
            color: root.boxColor
            focus: !root.secret

            Keys.onReturnPressed: root.reply(true)
            Keys.onEnterPressed: root.reply(true)
            Keys.onEscapePressed: root.reply(false)

            Rectangle {
                id: field

                x: 14
                y: 22
                width: parent.width - 28
                height: root.secret ? 40 : Math.max(40, question.implicitHeight + 20)
                radius: 3
                color: root.wrong ? Qt.rgba(root.alertColor.r, root.alertColor.g, root.alertColor.b, 0.12) : root.fieldColor

                TextInput {
                    id: input
                    visible: root.secret
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    color: root.textColor
                    font.family: root.fontFamily
                    font.pixelSize: 15
                    focus: root.secret

                    // steady cursor, hidden while the placeholder shows
                    cursorDelegate: Rectangle {
                        width: 1.5
                        color: root.textColor
                        visible: input.activeFocus && input.text !== ""
                    }

                    Keys.onReturnPressed: root.reply(true)
                    Keys.onEnterPressed: root.reply(true)
                    Keys.onEscapePressed: root.reply(false)

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        elide: Text.ElideMiddle
                        visible: input.text === ""
                        text: root.shortPrompt(root.prompt)
                        color: root.wrong ? root.alertColor : root.dimColor
                        font: input.font
                    }
                }

                // yes/no and message prompts: the question and the keys
                Text {
                    id: question
                    visible: !root.secret
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 24
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                    textFormat: Text.StyledText
                    // a second line (a new host's fingerprint) goes small and dim under the question
                    text: {
                        const esc = t => t.replace(/&/g, "&amp;").replace(/</g, "&lt;")
                        const lines = root.shortPrompt(root.prompt).split("\n")
                        return esc(lines[0])
                            + "<font color=\"" + root.dimColor + "\">  ·  "
                            + (root.kind === "none" ? "Enter" : "Enter allow, Esc deny") + "</font>"
                            + (lines.length > 1 ? "<br><font size=\"2\" color=\"" + root.dimColor + "\">"
                                + esc(lines.slice(1).join(" ")) + "</font>" : "")
                    }
                    color: root.textColor
                    font.family: root.fontFamily
                    font.pixelSize: 14
                }
            }
        }
    }
}
