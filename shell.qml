// ~/.config/quickshell/shell.qml

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.I3
import Quickshell.Widgets

ShellRoot {
    id: root

    property int currentWsNum: (I3.focusedWorkspace && I3.focusedWorkspace.num > 0) ? I3.focusedWorkspace.num : 1

    QtObject {
        id: theme
        property color bg: "#0b0b0d"
        property color bgCard: "#161618"
        property color bgHover: "#26262a"
        property color border: "#2f2f34"
        property color borderLight: "#3a3a40"
        property color fg: "#f4f4f5"
        property color fgMuted: "#a1a1aa"
        property color fgFaint: "#52525b"
        property color accent: "#d97706"
        property color success: "#22c55e"
        property color danger: "#ef4444"
        property string fontSans: "Inter, Noto Sans, sans-serif"
        property string fontMono: "JetBrains Mono, Fira Code, monospace"
        property string iconFont: "Symbols Nerd Font, Font Awesome 6 Free"
        readonly property int barHeight: 32
        readonly property int cardWidth: 360
        readonly property int maxCardHeight: 560
        readonly property int rowHeight: 38
        readonly property int radius: 4
    }

    QtObject {
        id: nav
        property bool launcherVisible: false
        property string view: "main"
        property int sel: 0
        property string search: ""
        property bool ethPopup: false
        property bool sysPopup: false
        property string projectName: ""
        property string projectLang: "Generic"
        property string inputPrompt: ""
        property string inputTemplate: ""
        property string inputValue: ""
        property string inputContext: ""
        property string pinValue: ""
        property string pendingPrivileged: ""
        property var fileResults: []
        property bool portsLoaded: false
        property bool portsLoading: false
    }

    QtObject {
        id: settingsState
        property string editor: "nvim"
        property string terminal: "foot"
        property string browser: "dillo"
        property string fileManager: "thunar"
        property string shell: "/bin/sh"
        property string customShell: "/usr/local/bin/bash"
        property string pin: ""
        property var fileAssoc: ({})
    }

    QtObject { id: pkgMgr; property string name: ""; property string installCmd: "" }

    QtObject {
        id: sysState
        property string os: "—"; property string kernel: "—"; property string arch: "—"
        property string host: "—"; property string user: "—"; property string uptime: "—"
        property string cpu: "—"; property string cores: "—"; property string mem: "—"
        property string disk: "—"; property string load: "—"; property string shell: "—"
        property string home: "—"; property string bootTime: "—"; property string procs: "—"
        property string tz: "—"; property string cpuFreq: "—"; property string cpuUsage: "—"
        property string memTotal: "—"; property string memUsed: "—"; property string memFree: "—"
        property string swapTotal: "—"; property string swapUsed: "—"
        property string diskTotal: "—"; property string diskUsed: "—"
        property string load1: "—"; property string load5: "—"; property string load15: "—"
        property string osVersion: "—"
    }

    QtObject {
        id: netState
        property string iface: "—"; property string ip: "—"; property string gw: "—"
        property string dns: "—"; property string ping: "—"; property string publicIp: "—"
        property string mac: "—"; property string mtu: "—"; property string ipv6: "—"
        property string linkState: "—"; property string connections: "—"; property string routes: "—"
        property string tcpEstablished: "—"; property string tcpListen: "—"; property string tcpTimeWait: "—"
        property string packetLoss: "—"
        property real rxSpeed: 0; property real txSpeed: 0
        property real rxTotal: 0; property real txTotal: 0
        property real lastRx: -1; property real lastTx: -1; property real lastSample: 0
        property var rxHistory: []
        property var txHistory: []
    }

    function s(v) { return (v === undefined || v === null) ? "" : String(v) }
    function fmtSpeed(b) { if (b < 1024) return b.toFixed(0) + " B/s"; if (b < 1048576) return (b / 1024).toFixed(1) + " KB/s"; return (b / 1048576).toFixed(1) + " MB/s" }
    function fmtBytes(b) { if (b < 1048576) return (b / 1024).toFixed(1) + " KB"; if (b < 1073741824) return (b / 1048576).toFixed(1) + " MB"; return (b / 1073741824).toFixed(2) + " GB" }
    function resolveIconPath(iconName) {
        if (!iconName) return ""
        var str = String(iconName)
        if (str.indexOf("/") === 0) return "file://" + str
        if (str.indexOf("file://") === 0) return str
        var p = ""
        try { p = Quickshell.iconPath(str, true) } catch (e) { p = "" }
        return p || ""
    }
    function currentEditor() { return settingsState.editor || "nvim" }
    function currentTerminal() { return settingsState.terminal || "foot" }
    function currentBrowser() { return settingsState.browser || "dillo" }
    function currentFileManager() { return settingsState.fileManager || "xdg-open" }
    function currentShell() { return settingsState.shell || "/bin/sh" }
    function currentCustomShell() { return settingsState.customShell || "/usr/local/bin/bash" }

    function spawnInTerminal(script) {
        var body = String(script || "").replace(/'/g, "'\\''")
        var pref = (settingsState.terminal || "foot").replace(/'/g, "'\\''")
        var chain =
            "if command -v '" + pref + "' >/dev/null 2>&1; then exec '" + pref + "' -e sh -c '" + body + "'; fi; " +
            "for t in foot alacritty st xterm konsole urxvt; do " +
            "  if command -v $t >/dev/null 2>&1; then exec $t -e sh -c '" + body + "'; fi; " +
            "done; " +
            "if command -v kitty >/dev/null 2>&1; then exec kitty sh -c '" + body + "'; fi; " +
            "if command -v wezterm >/dev/null 2>&1; then exec wezterm start -- sh -c '" + body + "'; fi; " +
            "if command -v notify-send >/dev/null 2>&1; then notify-send 'Quickshell' 'No terminal found — pkg install foot'; fi; " +
            "true"
        Quickshell.execDetached(["sh", "-c", chain])
    }

    function isInstalled(n) { for (var i = 0; i < pkgsInstalledModel.count; i++) if (pkgsInstalledModel.get(i).name === n) return true; return false }
    function installedVersion(n) { for (var i = 0; i < pkgsInstalledModel.count; i++) if (pkgsInstalledModel.get(i).name === n) return pkgsInstalledModel.get(i).version; return "" }
    function extOf(p) { var d = p.lastIndexOf("."); return d <= 0 ? "" : p.substring(d + 1).toLowerCase() }
    function assocFor(e) { var a = settingsState.fileAssoc; return (!a || !e) ? "" : s(a[e]) }
    function genUuid() { return "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, function(c) { var r = Math.random() * 16 | 0, v = c === "x" ? r : (r & 0x3 | 0x8); return v.toString(16) }) }
    function genPassword(len, kind) { var chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"; if (kind === "hex") chars = "0123456789abcdef"; else if (kind === "base64") chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"; var o = ""; for (var i = 0; i < len; i++) o += chars.charAt(Math.floor(Math.random() * chars.length)); return o }
    function tryEvalMath(q) { if (!q || q.length > 100 || !/[0-9]/.test(q) || !/[\+\-\*\/\(\)]/.test(q)) return null; if (!/^[0-9\.\+\-\*\/\(\)\s]+$/.test(q)) return null; try { var r = Function("'use strict'; return (" + q + ")")(); if (typeof r === "number" && isFinite(r)) return Math.floor(r) === r ? r : parseFloat(r.toFixed(10)) } catch (e) { return null } return null }
    function looksLikeUrl(q) { if (!q || q.length < 4) return false; if (/^https?:\/\//.test(q)) return true; if (/^www\.[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}/.test(q)) return true; return /^[a-zA-Z0-9][a-zA-Z0-9-]*\.[a-zA-Z]{2,}(\/.*)?$/.test(q) }
    function shellQuote(p) { var str = String(p); if (str.indexOf("$HOME") === 0) { var rest = str.substring(5).replace(/\\/g, "\\\\").replace(/"/g, "\\\"").replace(/`/g, "\\`").replace(/\$/g, "\\$"); return "\"$HOME" + rest + "\"" } return "'" + str.replace(/'/g, "'\\''") + "'" }

    function detectSmartQuery(q) {
        var ql = q.toLowerCase().trim()
        if (!ql || ql.length < 2) return null
        var nlMap = {
            "what is today": { cmd: "date", label: "today's date" },
            "what date is it": { cmd: "date", label: "today's date" },
            "what time is it": { cmd: "date '+%H:%M:%S'", label: "current time" },
            "what is my ip": { cmd: "curl -s ifconfig.me; echo", label: "public IP" },
            "my ip": { cmd: "curl -s ifconfig.me; echo", label: "public IP" },
            "local ip": { cmd: "ifconfig | grep 'inet ' | grep -v 127.0.0.1 | awk '{print $2}'", label: "local IP" },
            "how much disk": { cmd: "df -h", label: "disk usage" },
            "how much space": { cmd: "df -h", label: "disk usage" },
            "how much ram": { cmd: "top -b -n1 | head -5", label: "memory usage" },
            "who am i": { cmd: "whoami; id", label: "identity" },
            "where am i": { cmd: "pwd", label: "current directory" },
            "my hostname": { cmd: "hostname", label: "hostname" },
            "os": { cmd: "uname -a", label: "OS info" },
            "kernel": { cmd: "uname -a", label: "kernel info" },
            "ports": { cmd: "sockstat -4 -l", label: "open ports" },
            "routes": { cmd: "netstat -rn", label: "routing table" },
            "network": { cmd: "ifconfig", label: "network interfaces" }
        }
        if (nlMap[ql]) return { command: nlMap[ql].cmd, label: nlMap[ql].label }
        var runnables = ["ls", "cat", "head", "tail", "grep", "find", "ps", "du", "df", "date", "echo", "pwd", "whoami", "uname", "hostname", "uptime", "id", "which", "who", "w", "last", "mount", "free", "top", "htop", "curl", "wget", "ping", "dig", "nmap", "ss", "netstat", "ifconfig", "ip", "lsof", "kill", "pkill", "vmstat", "iostat", "dmesg", "sysctl", "zfs", "zpool", "jls", "pkg"]
        var firstWord = ql.split(" ")[0]
        if (runnables.indexOf(firstWord) !== -1) return { command: q, label: q }
        return null
    }

    function parseUtility(raw) {
        var q = String(raw || "").trim(); if (!q.length) return null
        var ql = q.toLowerCase()
        var m

        if (ql === "uuid" || ql === "uuid v4") { var u = genUuid(); return { type: "copy", title: u, subtitle: "UUID v4 · click to copy", value: u, icon: "\uf2c2" } }
        m = q.match(/^pw\s+(\d+)(?:\s+(hex|alnum|base64|sym))?$/i)
        if (m) { var n = parseInt(m[1]); if (n > 0 && n <= 128) { var k = (m[2] || "alnum").toLowerCase(); var p = genPassword(n, k); return { type: "copy", title: p, subtitle: n + "-char password · click to copy", value: p, icon: "\uf21b" } } }
        m = q.match(/^(?:base64|b64)\s+(.+)$/i); if (m) { try { var e = Qt.btoa(m[1]); return { type: "copy", title: e, subtitle: "Base64 encode · click to copy", value: e, icon: "\uf1c9" } } catch (x) { return null } }
        m = q.match(/^(?:unbase64|unb64)\s+(.+)$/i); if (m) { try { var d = Qt.atob(m[1]); return { type: "copy", title: d, subtitle: "Base64 decode · click to copy", value: d, icon: "\uf1c9" } } catch (x) { return null } }
        m = q.match(/^hex\s+(.+)$/i)
        if (m) { var hIn = m[1], hOut = ""; for (var i = 0; i < hIn.length; i++) { var h = hIn.charCodeAt(i).toString(16); while (h.length < 2) { h = "0" + h } hOut += h } return { type: "copy", title: hOut, subtitle: "Hex encode · click to copy", value: hOut, icon: "\uf121" } }
        m = q.match(/^unhex\s+(.+)$/i)
        if (m) { var uIn = m[1].replace(/\s+/g, ""); if (!/^[0-9a-fA-F]+$/.test(uIn) || uIn.length % 2 !== 0) return null; var uOut = ""; for (var i = 0; i < uIn.length; i += 2) { uOut += String.fromCharCode(parseInt(uIn.substr(i, 2), 16)) } return { type: "copy", title: uOut, subtitle: "Hex decode · click to copy", value: uOut, icon: "\uf121" } }
        m = q.match(/^rot13\s+(.+)$/i)
        if (m) { var rIn = m[1], rOut = ""; for (var i = 0; i < rIn.length; i++) { var c = rIn.charCodeAt(i); if (c >= 65 && c <= 90) rOut += String.fromCharCode((c - 65 + 13) % 26 + 65); else if (c >= 97 && c <= 122) rOut += String.fromCharCode((c - 97 + 13) % 26 + 97); else rOut += rIn[i] } return { type: "copy", title: rOut, subtitle: "ROT13 · click to copy", value: rOut, icon: "\uf0e2" } }
        m = q.match(/^upper\s+(.+)$/i); if (m) { var up = m[1].toUpperCase(); return { type: "copy", title: up, subtitle: "Uppercase · click to copy", value: up, icon: "\uf031" } }
        m = q.match(/^lower\s+(.+)$/i); if (m) { var lo = m[1].toLowerCase(); return { type: "copy", title: lo, subtitle: "Lowercase · click to copy", value: lo, icon: "\uf031" } }
        m = q.match(/^reverse\s+(.+)$/i); if (m) { var rv = m[1].split("").reverse().join(""); return { type: "copy", title: rv, subtitle: "Reversed · click to copy", value: rv, icon: "\uf0e2" } }
        m = q.match(/^count\s+([\s\S]+)$/i); if (m) { var ct = String(m[1].length); return { type: "copy", title: ct, subtitle: "Character count · click to copy", value: ct, icon: "\uf0cb" } }
        m = q.match(/^urlenc\s+(.+)$/i); if (m) { var ue = encodeURIComponent(m[1]); return { type: "copy", title: ue, subtitle: "URL-encoded · click to copy", value: ue, icon: "\uf0ac" } }
        m = q.match(/^urldec\s+(.+)$/i); if (m) { try { var ud = decodeURIComponent(m[1]); return { type: "copy", title: ud, subtitle: "URL-decoded · click to copy", value: ud, icon: "\uf0ac" } } catch (x) { return null } }
        m = q.match(/^md5\s+(.+)$/i); if (m) { var mIn = m[1].replace(/'/g, "'\\''"); return { type: "exec", title: "MD5: " + m[1], subtitle: "Compute MD5", cmd: "printf '%s' '" + mIn + "' | md5 2>/dev/null || printf '%s' '" + mIn + "' | md5sum", icon: "\uf132" } }
        m = q.match(/^sha256\s+(.+)$/i); if (m) { var sIn = m[1].replace(/'/g, "'\\''"); return { type: "exec", title: "SHA-256: " + m[1], subtitle: "Compute SHA-256", cmd: "printf '%s' '" + sIn + "' | sha256 2>/dev/null || printf '%s' '" + sIn + "' | sha256sum", icon: "\uf132" } }

        if (ql === "now" || ql === "time" || ql === "date") { var sec = Math.floor(Date.now() / 1000); return { type: "copy", title: sec + "", subtitle: "Unix timestamp · click to copy", value: sec + "", icon: "\uf017" } }
        if (/^\d{10}$/.test(q)) { var d10 = new Date(parseInt(q) * 1000); var h10 = Qt.formatDateTime(d10, "yyyy-MM-dd hh:mm:ss"); return { type: "copy", title: h10, subtitle: "Unix→date · click to copy", value: h10, icon: "\uf133" } }
        if (/^\d{13}$/.test(q)) { var h13 = Qt.formatDateTime(new Date(parseInt(q)), "yyyy-MM-dd hh:mm:ss"); return { type: "copy", title: h13, subtitle: "Unix-ms→date · click to copy", value: h13, icon: "\uf133" } }
        m = q.match(/^(?:port|who)\s+(\d+)$/i); if (m) return { type: "port", port: m[1], title: "Who owns port " + m[1] + "?", subtitle: "Look up the process", icon: "\uf085" }
        if (/^:\d+$/.test(q)) return { type: "port", port: q.substring(1), title: "Who owns port " + q.substring(1) + "?", subtitle: "Look up the process", icon: "\uf085" }
        m = q.match(/^kill\s+(.+)$/i); if (m) return { type: "kill", name: m[1], title: "Kill processes matching \"" + m[1] + "\"", subtitle: "Find and kill", icon: "\uf12d" }
        m = q.match(/^dig\s+(.+)$/i); if (m) return { type: "exec", title: "DNS: " + m[1], subtitle: "dig", cmd: "dig " + m[1] + " +short; echo; dig " + m[1], icon: "\uf0ac" }
        m = q.match(/^whois\s+(.+)$/i); if (m) return { type: "exec", title: "Whois: " + m[1], subtitle: "whois", cmd: "whois " + m[1], icon: "\uf0ac" }
        m = q.match(/^cert\s+(.+)$/i); if (m) return { type: "exec", title: "SSL cert: " + m[1], subtitle: "openssl", cmd: "echo | openssl s_client -servername " + m[1] + " -connect " + m[1] + ":443 2>/dev/null | openssl x509 -noout -subject -issuer -dates -ext subjectAltName", icon: "\uf023" }
        m = q.match(/^http\s+(GET|POST|PUT|DELETE|PATCH)\s+(\S+)(?:\s+([\s\S]+))?$/i)
        if (m) { var body = m[3] || ""; var bp = body ? " -d '" + body.replace(/'/g, "'\\''") + "' -H 'Content-Type: application/json'" : ""; var c = "if command -v curlie >/dev/null 2>&1; then curlie " + m[1] + " " + m[2] + bp + "; elif command -v http >/dev/null 2>&1; then http " + m[1] + " " + m[2] + bp + "; else curl -s -i -X " + m[1] + " " + m[2] + bp + "; fi"; return { type: "exec", title: m[1].toUpperCase() + " " + m[2], subtitle: "HTTP", cmd: c, icon: "\uf0ac" } }
        m = q.match(/^man\s+(.+)$/i); if (m) return { type: "exec", title: "man " + m[1], subtitle: "Man page", cmd: "man " + m[1], icon: "\uf02d" }
        m = q.match(/^(?:tldr|cheat)\s+(.+)$/i); if (m) return { type: "exec", title: "tldr " + m[1], subtitle: "Examples", cmd: "if command -v tldr >/dev/null 2>&1; then tldr " + m[1] + "; else curl -s cheat.sh/" + m[1] + " | less; fi", icon: "\uf02d" }
        m = q.match(/^rfc\s+(\d+)$/i); if (m) return { type: "url", title: "RFC " + m[1], subtitle: "Open in browser", url: "https://datatracker.ietf.org/doc/html/rfc" + m[1], icon: "\uf0ac" }
        m = q.match(/^docs\s+(.+)$/i); if (m) return { type: "url", title: "DevDocs: " + m[1], subtitle: "Search DevDocs", url: "https://devdocs.io/#q=" + encodeURIComponent(m[1]), icon: "\uf02d" }
        m = q.match(/^scan\s+(.+)$/i); if (m) return { type: "exec", title: "Port scan: " + m[1], subtitle: "nmap", cmd: "nmap -sT " + m[1], icon: "\uf06e" }
        if (ql === "secrets") return { type: "exec", title: "Scan for secrets", subtitle: "ripgrep ~/code", cmd: "cd ~/code && grep -rn -E 'AKIA[0-9A-Z]{16}|-----BEGIN.*PRIVATE KEY|ghp_[a-zA-Z0-9]{36}|sk-[a-zA-Z0-9]{20,}' . 2>/dev/null | grep -v '.git/' | grep -v 'node_modules' | head -40", icon: "\uf132" }
        if (ql === "license") return { type: "exec", title: "Detect licenses", subtitle: "Scan ~/code", cmd: "for d in ~/code/*/; do if [ -f \"$d/LICENSE\" ]; then lic=$(head -1 \"$d/LICENSE\" | cut -c1-60); echo \"$(basename $d): $lic\"; fi; done | head -30", icon: "\uf02d" }
        if (ql === "service" || ql === "services") return { type: "exec", title: "Service status", subtitle: "service -l", cmd: "service -l 2>/dev/null || service -e 2>/dev/null || echo 'No services'", icon: "\uf013" }
        if (ql === "zfs" || ql === "snap") return { type: "exec", title: "ZFS datasets & snapshots", subtitle: "zfs list", cmd: "zfs list -o name,used,avail,refer 2>/dev/null; echo; zfs list -t snapshot -o name,used,creation -s creation 2>/dev/null | tail -15", icon: "\uf0a0" }
        if (ql === "jails") return { type: "exec", title: "Jail list", subtitle: "jls", cmd: "jls 2>/dev/null || echo 'No jails'", icon: "\uf0c2" }
        if (ql === "mount" || ql === "mounts") return { type: "exec", title: "Mounted filesystems", subtitle: "mount", cmd: "mount", icon: "\uf0c7" }
        if (ql === "wifi") return { type: "exec", title: "Wi-Fi scan", subtitle: "ifconfig + scan", cmd: "ifconfig; echo; if command -v wpa_cli >/dev/null 2>&1; then wpa_cli scan_results 2>/dev/null | head -20; else ifconfig wlan0 scan 2>/dev/null | head -30; fi", icon: "\uf1eb" }
        if (ql === "ssh-keys") return { type: "exec", title: "SSH keys", subtitle: "~/.ssh", cmd: "ls -la ~/.ssh/ 2>/dev/null; echo; for f in ~/.ssh/id_*; do if [ -f \"$f\" ] && [[ \"$f\" != *.pub ]]; then echo \"$(basename $f): $(ssh-keygen -l -f $f 2>/dev/null)\"; fi; done", icon: "\uf084" }
        if (ql === "gpg") return { type: "exec", title: "GPG keys", subtitle: "gpg --list-keys", cmd: "gpg --list-keys 2>/dev/null || echo 'No GPG keys'", icon: "\uf023" }
        if (ql === "big") return { type: "exec", title: "Disk hogs in ~/code", subtitle: "du -sh", cmd: "cd ~/code && du -sh */ 2>/dev/null | sort -rh | head -20", icon: "\uf1c6" }
        return null
    }

    ListModel { id: appsModel }
    ListModel { id: filteredAppsModel }
    ListModel { id: pkgsSearchModel }
    ListModel { id: filteredPkgsSearchModel }
    ListModel { id: pkgsInstalledModel }
    ListModel { id: filteredPkgsInstalledModel }
    ListModel { id: portsModel }
    ListModel { id: filteredPortsModel }
    ListModel { id: globalSearchModel }
    ListModel { id: browserListModel }
    ListModel { id: terminalListModel }
    ListModel { id: editorListModel }
    ListModel { id: pkgMgrModel }
    ListModel { id: projectsListModel }
    ListModel { id: projectsMenuModel }
    ListModel { id: reposListModel }
    ListModel { id: tmuxListModel }
    ListModel { id: sshListModel }
    ListModel { id: historyListModel }
    ListModel { id: scriptsListModel }
    ListModel { id: myFilesModel }
    ListModel { id: fileAssocModel }
    ListModel { id: fileMgrListModel }
    ListModel { id: filteredFontFamiliesModel }

    ListModel {
        id: helpModel
        ListElement { type: "header"; text: "GETTING STARTED"; key: ""; desc: "" }
        ListElement { type: "key"; text: ""; key: "SUPER + Space"; desc: "Open or close launcher" }
        ListElement { type: "key"; text: ""; key: "Type"; desc: "Search apps, files, actions, commands" }
        ListElement { type: "key"; text: ""; key: "↑ / ↓"; desc: "Move highlight" }
        ListElement { type: "key"; text: ""; key: "Enter"; desc: "Run / open / apply" }
        ListElement { type: "key"; text: ""; key: "Esc"; desc: "Clear search, then back" }
        ListElement { type: "header"; text: "SMART COMMANDS"; key: ""; desc: "" }
        ListElement { type: "key"; text: ""; key: "ls / date / pwd"; desc: "Offer Run + Explain" }
        ListElement { type: "key"; text: ""; key: "what is today"; desc: "Runs date" }
        ListElement { type: "key"; text: ""; key: "how much disk"; desc: "Runs df -h" }
        ListElement { type: "key"; text: ""; key: "what is my ip"; desc: "Public IP" }
        ListElement { type: "header"; text: "GENERATORS"; key: ""; desc: "" }
        ListElement { type: "key"; text: ""; key: "uuid / pw 32 / now"; desc: "Generate values" }
        ListElement { type: "key"; text: ""; key: "base64 hello"; desc: "Encode · click to copy" }
        ListElement { type: "key"; text: ""; key: "unbase64 aGVsbG8="; desc: "Decode · click to copy" }
        ListElement { type: "key"; text: ""; key: "hex hello"; desc: "Hex encode · click to copy" }
        ListElement { type: "key"; text: ""; key: "unhex 68656c6c6f"; desc: "Hex decode · click to copy" }
        ListElement { type: "key"; text: ""; key: "rot13 hello"; desc: "ROT13 · click to copy" }
        ListElement { type: "key"; text: ""; key: "md5 hello / sha256 hello"; desc: "Hash · runs in terminal" }
        ListElement { type: "key"; text: ""; key: "urlenc foo bar"; desc: "URL-encode · click to copy" }
        ListElement { type: "key"; text: ""; key: "count hello"; desc: "Character count" }
        ListElement { type: "header"; text: "POWER"; key: ""; desc: "" }
        ListElement { type: "key"; text: ""; key: "PIN (6+ chars)"; desc: "Required for privileged actions" }
    }

    ListModel {
        id: mainMenuModel
        ListElement { icon: "\uf00a"; label: "Apps"; action: "apps" }
        ListElement { icon: "\uf1fc"; label: "Style"; action: "style" }
        ListElement { icon: "\uf013"; label: "Setup"; action: "setup" }
        ListElement { icon: "\uf019"; label: "Install"; action: "install" }
        ListElement { icon: "\uf021"; label: "Update"; action: "update" }
        ListElement { icon: "\uf121"; label: "Projects"; action: "projects" }
        ListElement { icon: "\uf0e7"; label: "Actions"; action: "actions" }
        ListElement { icon: "\uf013"; label: "System"; action: "system" }
        ListElement { icon: "\uf011"; label: "Power"; action: "power" }
        ListElement { icon: "\uf05a"; label: "About"; action: "about" }
    }

    ListModel {
        id: devToolsMenuModel
        ListElement { icon: "\uf1d3"; label: "Git"; desc: "Pick a repo → status, log, pull, push, commit"; action: "git" }
        ListElement { icon: "\uf09b"; label: "Clone Git repo"; desc: "Clone a repo into ~/code"; action: "git-clone" }
        ListElement { icon: "\uf07b"; label: "Add existing repo"; desc: "Symlink an existing directory into ~/code"; action: "git-add" }
        ListElement { icon: "\uf0ad"; label: "Dev Utilities"; desc: "HTTP, DNS, cert, base64, hashes, encodings"; action: "devutilities" }
        ListElement { icon: "\uf1da"; label: "History"; desc: "Shell + clipboard history"; action: "history" }
        ListElement { icon: "\uf0ac"; label: "Repos"; desc: "Multi-repo dashboard"; action: "repos" }
        ListElement { icon: "\uf084"; label: "SSH"; desc: "Hosts from ~/.ssh/config"; action: "ssh" }
        ListElement { icon: "\uf489"; label: "Tmux"; desc: "Live tmux sessions"; action: "tmux" }
        ListElement { icon: "\uf0e7"; label: "Infra"; desc: "Services, ZFS, jails, mounts, wifi, CVE"; action: "infra" }
        ListElement { icon: "\uf002"; label: "Search files (rg)"; desc: "ripgrep across ~/code"; action: "rg" }
        ListElement { icon: "\uf07b"; label: "Find files (fd)"; desc: "fd find by name"; action: "fd" }
        ListElement { icon: "\uf02d"; label: "Pretty print (bat)"; desc: "Syntax highlighting"; action: "bat" }
        ListElement { icon: "\uf0db"; label: "JSON (jq)"; desc: "Format / query JSON"; action: "jq" }
        ListElement { icon: "\uf1c6"; label: "Disk usage (ncdu)"; desc: "Interactive disk usage"; action: "ncdu" }
        ListElement { icon: "\uf085"; label: "Processes (htop)"; desc: "Interactive process viewer"; action: "htop" }
        ListElement { icon: "\uf0e7"; label: "pkg audit"; desc: "Security audit"; action: "pkg-audit" }
        ListElement { icon: "\uf021"; label: "freebsd-update"; desc: "Fetch + install updates"; action: "freebsd-update" }
        ListElement { icon: "\uf013"; label: "sysrc"; desc: "Edit /etc/rc.conf"; action: "sysrc" }
        ListElement { icon: "\uf0c0"; label: "Containers"; desc: "Docker / Podman status"; action: "containers" }
        ListElement { icon: "\uf121"; label: "Nix"; desc: "Nix info"; action: "nix" }
        ListElement { icon: "\uf1d3"; label: "lazygit"; desc: "Terminal UI for git"; action: "lazygit" }
        ListElement { icon: "\uf1da"; label: "tig"; desc: "Text-mode git"; action: "tig" }
        ListElement { icon: "\uf0e2"; label: "delta"; desc: "Better git diffs"; action: "delta" }
        ListElement { icon: "\uf002"; label: "fzf"; desc: "Fuzzy finder"; action: "fzf" }
        ListElement { icon: "\uf07b"; label: "zoxide"; desc: "Smarter cd"; action: "zoxide" }
        ListElement { icon: "\uf013"; label: "direnv"; desc: "Per-dir env"; action: "direnv" }
        ListElement { icon: "\uf0c3"; label: "pre-commit"; desc: "Git hooks"; action: "pre-commit" }
        ListElement { icon: "\uf06e"; label: "shellcheck"; desc: "Shell linter"; action: "shellcheck" }
        ListElement { icon: "\uf0d0"; label: "shfmt"; desc: "Shell formatter"; action: "shfmt" }
        ListElement { icon: "\uf0c0"; label: "hadolint"; desc: "Dockerfile linter"; action: "hadolint" }
        ListElement { icon: "\uf132"; label: "trivy"; desc: "Vulnerability scanner"; action: "trivy" }
        ListElement { icon: "\uf1c6"; label: "dust"; desc: "Intuitive du"; action: "dust" }
        ListElement { icon: "\uf085"; label: "procs"; desc: "Modern ps"; action: "procs" }
        ListElement { icon: "\uf0e2"; label: "sd"; desc: "Find & replace"; action: "sd" }
        ListElement { icon: "\uf0db"; label: "yq"; desc: "YAML processor"; action: "yq" }
        ListElement { icon: "\uf0ac"; label: "xh"; desc: "HTTP client"; action: "xh" }
        ListElement { icon: "\uf0ac"; label: "mtr"; desc: "Network diagnostic"; action: "mtr" }
        ListElement { icon: "\uf0ac"; label: "dog"; desc: "DNS client"; action: "dog" }
        ListElement { icon: "\uf0e7"; label: "hyperfine"; desc: "Benchmark commands"; action: "hyperfine" }
        ListElement { icon: "\uf085"; label: "bandwhich"; desc: "Bandwidth by process"; action: "bandwhich" }
        ListElement { icon: "\uf1d3"; label: "go build"; desc: "go build ./..."; action: "go-build" }
        ListElement { icon: "\uf0c3"; label: "go test"; desc: "go test ./..."; action: "go-test" }
        ListElement { icon: "\uf0ad"; label: "go mod tidy"; desc: "Tidy modules"; action: "go-tidy" }
        ListElement { icon: "\uf06e"; label: "go vet"; desc: "go vet ./..."; action: "go-vet" }
        ListElement { icon: "\uf085"; label: "golangci-lint"; desc: "Go linter bundle"; action: "golangci" }
        ListElement { icon: "\uf0c3"; label: "gotestsum"; desc: "Pretty go test output"; action: "gotestsum" }
        ListElement { icon: "\uf085"; label: "air"; desc: "Go live reload"; action: "air" }
        ListElement { icon: "\uf1d3"; label: "cargo watch"; desc: "Watch + rebuild"; action: "cargo-watch" }
        ListElement { icon: "\uf0db"; label: "cargo tree"; desc: "Dependency tree"; action: "cargo-tree" }
        ListElement { icon: "\uf085"; label: "cargo expand"; desc: "Expand macros"; action: "cargo-expand" }
        ListElement { icon: "\uf085"; label: "cargo udeps"; desc: "Find unused deps"; action: "cargo-udeps" }
        ListElement { icon: "\uf085"; label: "cargo machete"; desc: "Unused deps (fast)"; action: "cargo-machete" }
        ListElement { icon: "\uf0c3"; label: "cargo nextest"; desc: "Next-gen test runner"; action: "cargo-nextest" }
        ListElement { icon: "\uf0c3"; label: "cargo deny"; desc: "License + advisories"; action: "cargo-deny" }
        ListElement { icon: "\uf0c3"; label: "cargo bloat"; desc: "Binary size analysis"; action: "cargo-bloat" }
        ListElement { icon: "\uf06e"; label: "ruff"; desc: "Python linter"; action: "ruff" }
        ListElement { icon: "\uf0d0"; label: "black"; desc: "Python formatter"; action: "black" }
        ListElement { icon: "\uf0c3"; label: "mypy"; desc: "Python type checker"; action: "mypy" }
        ListElement { icon: "\uf0c3"; label: "pyright"; desc: "Python type checker"; action: "pyright" }
        ListElement { icon: "\uf085"; label: "pytest"; desc: "Python test runner"; action: "pytest" }
        ListElement { icon: "\uf06e"; label: "eslint"; desc: "JS/TS linter"; action: "eslint" }
        ListElement { icon: "\uf0d0"; label: "prettier"; desc: "JS/TS formatter"; action: "prettier" }
        ListElement { icon: "\uf085"; label: "biome"; desc: "Fast JS/TS linter + formatter"; action: "biome" }
        ListElement { icon: "\uf0c3"; label: "vitest"; desc: "JS test runner"; action: "vitest" }
        ListElement { icon: "\uf036"; label: "tokei"; desc: "Lines of code by language"; action: "tokei" }
        ListElement { icon: "\uf036"; label: "scc"; desc: "Fast LOC counter"; action: "scc" }
        ListElement { icon: "\uf0ac"; label: "lychee"; desc: "Link checker"; action: "lychee" }
        ListElement { icon: "\uf06e"; label: "actionlint"; desc: "GitHub Actions linter"; action: "actionlint" }
        ListElement { icon: "\uf1c0"; label: "pgcli"; desc: "Postgres CLI"; action: "pgcli" }
        ListElement { icon: "\uf1c0"; label: "mycli"; desc: "MySQL CLI"; action: "mycli" }
        ListElement { icon: "\uf1c0"; label: "litecli"; desc: "SQLite CLI"; action: "litecli" }
        ListElement { icon: "\uf0ad"; label: "terraform fmt"; desc: "Format .tf"; action: "tf-fmt" }
        ListElement { icon: "\uf085"; label: "terraform validate"; desc: "Validate config"; action: "tf-validate" }
        ListElement { icon: "\uf085"; label: "terraform plan"; desc: "Preview changes"; action: "tf-plan" }
        ListElement { icon: "\uf1b2"; label: "zellij"; desc: "Modern multiplexer"; action: "zellij" }
        ListElement { icon: "\uf085"; label: "btop"; desc: "Resource monitor"; action: "btop" }
        ListElement { icon: "\uf085"; label: "glances"; desc: "System monitoring"; action: "glances" }
        ListElement { icon: "\uf0ac"; label: "iftop"; desc: "Live bandwidth per connection"; action: "iftop" }
        ListElement { icon: "\uf0ac"; label: "nethogs"; desc: "Bandwidth per process"; action: "nethogs" }
        ListElement { icon: "\uf0ac"; label: "ss / netstat"; desc: "Active sockets"; action: "ss" }
        ListElement { icon: "\uf0ac"; label: "traceroute"; desc: "Path to host"; action: "traceroute" }
        ListElement { icon: "\uf0ac"; label: "websocat"; desc: "WebSocket client"; action: "websocat" }
        ListElement { icon: "\uf132"; label: "gitleaks"; desc: "Secrets scanner"; action: "gitleaks" }
        ListElement { icon: "\uf132"; label: "trufflehog"; desc: "Secrets in git"; action: "trufflehog" }
        ListElement { icon: "\uf06e"; label: "semgrep"; desc: "Static analysis"; action: "semgrep" }
        ListElement { icon: "\uf1b2"; label: "kubectl"; desc: "Kubernetes CLI"; action: "kubectl" }
        ListElement { icon: "\uf1b2"; label: "k9s"; desc: "Kubernetes TUI"; action: "k9s" }
        ListElement { icon: "\uf023"; label: "openssl"; desc: "OpenSSL version"; action: "openssl" }
        ListElement { icon: "\uf023"; label: "gpg list keys"; desc: "gpg --list-keys"; action: "gpg-list" }
        ListElement { icon: "\uf02d"; label: "xxd"; desc: "Hex dump a file"; action: "xxd" }
        ListElement { icon: "\uf02d"; label: "hexdump"; desc: "Hex view"; action: "hexdump" }
        ListElement { icon: "\uf132"; label: "sha256"; desc: "SHA-256 a file"; action: "sha256" }
        ListElement { icon: "\uf132"; label: "md5"; desc: "MD5 a file"; action: "md5" }
        ListElement { icon: "\uf019"; label: "curl"; desc: "Download from URL"; action: "curl" }
        ListElement { icon: "\uf019"; label: "wget"; desc: "Download from URL"; action: "wget" }
        ListElement { icon: "\uf0e7"; label: "strace"; desc: "Trace syscalls"; action: "strace" }
        ListElement { icon: "\uf085"; label: "lsof"; desc: "Open files"; action: "lsof" }
        ListElement { icon: "\uf0e2"; label: "watch"; desc: "Repeat command every 2s"; action: "watch" }
        ListElement { icon: "\uf02d"; label: "glow"; desc: "Markdown viewer"; action: "glow" }
        ListElement { icon: "\uf0db"; label: "xsv"; desc: "CSV toolkit"; action: "xsv" }
    }

    ListModel {
        id: gitMenuModel
        ListElement { icon: "\uf1d3"; label: "Status"; action: "git-status" }
        ListElement { icon: "\uf1da"; label: "Log"; action: "git-log" }
        ListElement { icon: "\uf1da"; label: "Log (graph)"; action: "git-log-graph" }
        ListElement { icon: "\uf0db"; label: "Branches"; action: "git-branches" }
        ListElement { icon: "\uf078"; label: "Pull"; action: "git-pull" }
        ListElement { icon: "\uf093"; label: "Push"; action: "git-push" }
        ListElement { icon: "\uf0e2"; label: "View Diff"; action: "git-diff" }
        ListElement { icon: "\uf187"; label: "Stash"; action: "git-stash" }
        ListElement { icon: "\uf044"; label: "Commit"; action: "commit" }
        ListElement { icon: "\uf067"; label: "Checkout Branch"; action: "checkout-branch" }
        ListElement { icon: "\uf0d8"; label: "Create Branch"; action: "create-branch" }
        ListElement { icon: "\uf02b"; label: "Create Tag"; action: "git-tag" }
        ListElement { icon: "\uf007"; label: "Blame File"; action: "git-blame" }
        ListElement { icon: "\uf0e2"; label: "Undo Last Commit"; action: "git-undo" }
        ListElement { icon: "\uf12d"; label: "Discard All"; action: "git-discard" }
    }

    ListModel {
        id: devMenuModel
        ListElement { icon: "\uf0ac"; label: "HTTP request"; action: "hint-http" }
        ListElement { icon: "\uf1c9"; label: "Base64 encode"; action: "hint-b64" }
        ListElement { icon: "\uf017"; label: "Timestamp"; action: "hint-ts" }
        ListElement { icon: "\uf21b"; label: "Password generator"; action: "hint-pw" }
        ListElement { icon: "\uf2c2"; label: "Generate UUID"; action: "hint-uuid" }
        ListElement { icon: "\uf002"; label: "Search projects"; action: "hint-grep" }
        ListElement { icon: "\uf0e2"; label: "Compare files"; action: "hint-diff" }
        ListElement { icon: "\uf132"; label: "Scan for secrets"; action: "hint-secrets" }
        ListElement { icon: "\uf02d"; label: "Detect licenses"; action: "hint-license" }
        ListElement { icon: "\uf0ac"; label: "DNS lookup"; action: "hint-dig" }
        ListElement { icon: "\uf023"; label: "SSL cert inspector"; action: "hint-cert" }
        ListElement { icon: "\uf06e"; label: "Port scan host"; action: "hint-scan" }
        ListElement { icon: "\uf085"; label: "Who owns a port"; action: "hint-port" }
    }

    ListModel {
        id: infraMenuModel
        ListElement { icon: "\uf013"; label: "Service status"; action: "service" }
        ListElement { icon: "\uf0a0"; label: "ZFS datasets & snapshots"; action: "zfs" }
        ListElement { icon: "\uf0c2"; label: "Jails"; action: "jails" }
        ListElement { icon: "\uf0c7"; label: "Mounted filesystems"; action: "mount" }
        ListElement { icon: "\uf1eb"; label: "Wi-Fi scan"; action: "wifi" }
        ListElement { icon: "\uf06e"; label: "CVE scan (pkg audit)"; action: "cve-scan" }
        ListElement { icon: "\uf1c6"; label: "Disk hogs in ~/code"; action: "big" }
        ListElement { icon: "\uf1f8"; label: "Clean stale artifacts"; action: "clean" }
    }

    ListModel {
        id: actionsMenuModel
        ListElement { icon: "\uf023"; label: "Lock Screen"; action: "lock" }
        ListElement { icon: "\uf08b"; label: "Log Out"; action: "logout" }
        ListElement { icon: "\uf186"; label: "Suspend"; action: "suspend" }
        ListElement { icon: "\uf021"; label: "Reboot"; action: "reboot" }
        ListElement { icon: "\uf011"; label: "Power Off"; action: "poweroff" }
        ListElement { icon: "\uf01e"; label: "Reload Sway"; action: "reload-sway" }
        ListElement { icon: "\uf030"; label: "Take Screenshot"; action: "screenshot" }
        ListElement { icon: "\uf1f8"; label: "Empty Trash"; action: "empty-trash" }
    }

    ListModel {
        id: systemMenuModel
        ListElement { icon: "\uf013"; label: "Service Status"; action: "service-status" }
        ListElement { icon: "\uf085"; label: "Running Processes"; action: "processes" }
        ListElement { icon: "\uf0e7"; label: "Top CPU Processes"; action: "top-cpu" }
        ListElement { icon: "\uf0e7"; label: "Top Memory Processes"; action: "top-mem" }
        ListElement { icon: "\uf02d"; label: "View System Logs"; action: "dmesg" }
        ListElement { icon: "\uf0e7"; label: "Disk Usage"; action: "disk-usage-home" }
        ListElement { icon: "\uf0e7"; label: "Mounted Filesystems"; action: "mounts" }
        ListElement { icon: "\uf0e7"; label: "Network Interfaces"; action: "ifaces" }
        ListElement { icon: "\uf0e7"; label: "System Uptime"; action: "uptime" }
        ListElement { icon: "\uf0e7"; label: "Active Connections"; action: "sockets" }
    }

    ListModel {
        id: styleMenuModel
        ListElement { icon: "\uf1fc"; label: "Themes"; view: "style-themes" }
        ListElement { icon: "\uf03e"; label: "Backgrounds"; view: "style-backgrounds" }
        ListElement { icon: "\uf031"; label: "Interface Font"; view: "style-font-sans" }
        ListElement { icon: "\uf031"; label: "Monospace Font"; view: "style-font-mono" }
    }

    ListModel {
        id: powerMenuModel
        ListElement { icon: "\uf023"; label: "Lock Screen"; action: "lock" }
        ListElement { icon: "\uf08b"; label: "Log Out"; action: "logout" }
        ListElement { icon: "\uf186"; label: "Suspend"; action: "suspend" }
        ListElement { icon: "\uf021"; label: "Reboot"; action: "reboot" }
        ListElement { icon: "\uf011"; label: "Power Off"; action: "poweroff" }
    }

    ListModel {
        id: projectLangModel
        ListElement { name: "Generic" }
        ListElement { name: "Rust" }
        ListElement { name: "Python" }
        ListElement { name: "Node" }
        ListElement { name: "Go" }
        ListElement { name: "C" }
    }

    ListModel {
        id: themesModel
        ListElement { name: "Slate"; bg: "#0b0b0d"; fg: "#f4f4f5"; accent: "#d97706" }
        ListElement { name: "Zinc"; bg: "#18181b"; fg: "#fafafa"; accent: "#a1a1aa" }
        ListElement { name: "Neutral"; bg: "#171717"; fg: "#f5f5f5"; accent: "#737373" }
        ListElement { name: "Stone"; bg: "#1c1917"; fg: "#f5f5f4"; accent: "#a8a29e" }
        ListElement { name: "Dracula"; bg: "#282a36"; fg: "#f8f8f2"; accent: "#ff79c6" }
        ListElement { name: "Nord"; bg: "#2e3440"; fg: "#d8dee9"; accent: "#88c0d0" }
        ListElement { name: "Gruvbox Dark"; bg: "#282828"; fg: "#ebdbb2"; accent: "#fabd2f" }
        ListElement { name: "Tokyo Night"; bg: "#1a1b26"; fg: "#c0caf5"; accent: "#7aa2f7" }
        ListElement { name: "Catppuccin Mocha"; bg: "#1e1e2e"; fg: "#cdd6f4"; accent: "#cba6f7" }
        ListElement { name: "GitHub Dark"; bg: "#0d1117"; fg: "#c9d1d9"; accent: "#58a6ff" }
        ListElement { name: "One Dark"; bg: "#282c34"; fg: "#abb2bf"; accent: "#61afef" }
        ListElement { name: "Ayu Dark"; bg: "#0a0e14"; fg: "#b3b1ad"; accent: "#ffb454" }
        ListElement { name: "Palenight"; bg: "#292d3e"; fg: "#a6accd"; accent: "#c792ea" }
        ListElement { name: "Horizon"; bg: "#1c1e26"; fg: "#d5d8da"; accent: "#e95678" }
        ListElement { name: "Everforest"; bg: "#2d353b"; fg: "#d3c6aa"; accent: "#a7c080" }
        ListElement { name: "Kanagawa"; bg: "#1f1f28"; fg: "#dcd7ba"; accent: "#7e9cd8" }
        ListElement { name: "Rose Pine"; bg: "#191724"; fg: "#e0def4"; accent: "#ebbcba" }
        ListElement { name: "Solarized Dark"; bg: "#002b36"; fg: "#839496"; accent: "#268bd2" }
        ListElement { name: "Night Owl"; bg: "#011627"; fg: "#d6deeb"; accent: "#7fdbca" }
        ListElement { name: "Flexoki"; bg: "#100F0F"; fg: "#CECDC3"; accent: "#879A39" }
        ListElement { name: "Nord Light"; bg: "#eceff4"; fg: "#2e3440"; accent: "#5e81ac" }
        ListElement { name: "Solarized Light"; bg: "#fdf6e3"; fg: "#657b83"; accent: "#268bd2" }
        ListElement { name: "Tokyo Night Storm"; bg: "#24283b"; fg: "#c0caf5"; accent: "#7aa2f7" }
        ListElement { name: "Everforest Light"; bg: "#fdf6e3"; fg: "#5c6a72"; accent: "#8da101" }
        ListElement { name: "Rosé Pine Dawn"; bg: "#faf4ed"; fg: "#575279"; accent: "#d7827e" }
        ListElement { name: "Kanagawa Dragon"; bg: "#181616"; fg: "#c5c9c5"; accent: "#8ba4b0" }
        ListElement { name: "Oxocarbon"; bg: "#161616"; fg: "#f2f4f8"; accent: "#00ddff" }
        ListElement { name: "Poimandres"; bg: "#1b1e28"; fg: "#a6accd"; accent: "#add7ff" }
        ListElement { name: "Vitesse"; bg: "#121212"; fg: "#dbd7ca"; accent: "#4d9375" }
        ListElement { name: "Vesper"; bg: "#101010"; fg: "#d4d4d4"; accent: "#ffc799" }
    }
    ListModel { id: filteredThemesModel }

    ListModel {
        id: bgsModel
        ListElement { name: "Mountain Lake"; url: "https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Forest Mist"; url: "https://images.unsplash.com/photo-1448375240586-882707db888b?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Calm Waters"; url: "https://images.unsplash.com/photo-1470770841072-f978cf4d019e?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Tokyo Night"; url: "https://images.unsplash.com/photo-1542051841857-5f90071e7989?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Cyberpunk"; url: "https://images.unsplash.com/photo-1542831371-29b0f74f9713?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Starfield"; url: "https://images.unsplash.com/photo-1419242902214-272b3f66ee7a?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Aurora"; url: "https://images.unsplash.com/photo-1531366936337-7c912a4589a7?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Minimal Arch"; url: "https://images.unsplash.com/photo-1557672172-298e090bd0f1?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Geometric"; url: "https://images.unsplash.com/photo-1550684848-fac1c5b4e853?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Monochrome"; url: "https://images.unsplash.com/photo-1477959858617-67f85cf4f1df?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Waterfall"; url: "https://images.unsplash.com/photo-1432405972618-c60b0225b8f9?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Desert Dunes"; url: "https://images.unsplash.com/photo-1509316975850-ff9c5deb0cd9?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Northern Lights"; url: "https://images.unsplash.com/photo-1483347756197-71ef80e95f73?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Ocean Waves"; url: "https://images.unsplash.com/photo-1505142468610-359e7d316be0?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Pine Forest"; url: "https://images.unsplash.com/photo-1441974231531-c6227db76b6e?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Sunset Beach"; url: "https://images.unsplash.com/photo-1507525428034-b723cf961d3e?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "City Skyline"; url: "https://images.unsplash.com/photo-1480714378408-67cf0d13bc1b?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Abstract Fluid"; url: "https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Concrete Wall"; url: "https://images.unsplash.com/photo-1486406146926-c627a92ad1ab?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Marble"; url: "https://images.unsplash.com/photo-1517646287270-a5a9ca602e5c?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Gradient Mesh"; url: "https://images.unsplash.com/photo-1557682250-33bd709cbe85?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Circuit Pattern"; url: "https://images.unsplash.com/photo-1518770660439-4636190af475?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Binary Code"; url: "https://images.unsplash.com/photo-1526374965328-7f61d4dc18c5?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Fiber Optics"; url: "https://images.unsplash.com/photo-1544197150-b99a580bb7a8?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Blueprint Grid"; url: "https://images.unsplash.com/photo-1581091226825-a6a2a5aee158?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Neural Network"; url: "https://images.unsplash.com/photo-1509228468518-180dd4864904?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Autumn Path"; url: "https://images.unsplash.com/photo-1477414348463-c0eb7f1359b6?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Green Valley"; url: "https://images.unsplash.com/photo-1500534623283-312aade485b7?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Purple Hills"; url: "https://images.unsplash.com/photo-1501785888041-af3ef285b470?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Dark Forest"; url: "https://images.unsplash.com/photo-1448375240586-882707db888b?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Snowy Peak"; url: "https://images.unsplash.com/photo-1483366774565-c783b9f70e2c?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Calm Sea"; url: "https://images.unsplash.com/photo-1507525428034-b723cf961d3e?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Mountain Sunset"; url: "https://images.unsplash.com/photo-1501785888041-af3ef285b470?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Green Hills"; url: "https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Coastal Cliffs"; url: "https://images.unsplash.com/photo-1500530855697-b586d89ba3ee?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Rainy Window"; url: "https://images.unsplash.com/photo-1515694346937-94d85e41e6f0?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Desert Road"; url: "https://images.unsplash.com/photo-1509316785289-025f5b846b35?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Misty Lake"; url: "https://images.unsplash.com/photo-1497436072909-60f360e1d4b1?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Starry Desert"; url: "https://images.unsplash.com/photo-1444703686981-a3abbc4d4fe3?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Tokyo Streets"; url: "https://images.unsplash.com/photo-1513407030348-c983a97b98d8?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Volcano"; url: "https://images.unsplash.com/photo-1462331940025-496dfbfc7564?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Winter Cabin"; url: "https://images.unsplash.com/photo-1482192505345-5655af888cc4?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Canyon"; url: "https://images.unsplash.com/photo-1474044159687-1ee9f3a51722?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Bamboo Forest"; url: "https://images.unsplash.com/photo-1524609847964-0e97e7d0f9b1?q=80&w=1920&h=1080&fit=crop" }
        ListElement { name: "Lavender Field"; url: "https://images.unsplash.com/photo-1499002238440-d264edd596ec?q=80&w=1920&h=1080&fit=crop" }
    }
    ListModel { id: filteredBgsModel }

    ListModel {
        id: setupMenuModel
        ListElement { icon: "\uf0ac"; label: "Browser"; view: "setup-browser" }
        ListElement { icon: "\uf120"; label: "Terminal"; view: "setup-terminal" }
        ListElement { icon: "\uf044"; label: "Text Editor"; view: "setup-editor" }
        ListElement { icon: "\uf07b"; label: "File Manager"; view: "setup-filemanager" }
        ListElement { icon: "\uf120"; label: "Custom Shell"; view: "setup-customshell" }
        ListElement { icon: "\uf15b"; label: "File Associations"; view: "setup-assoc" }
        ListElement { icon: "\uf084"; label: "Keybindings"; view: "setup-keybinds" }
    }

    ListModel {
        id: installMenuModel
        ListElement { icon: "\uf019"; label: "pkg"; view: "install-pkg" }
        ListElement { icon: "\uf0ad"; label: "ports"; view: "install-ports" }
        ListElement { icon: "\uf09b"; label: "git repo"; view: "install-git" }
        ListElement { icon: "\uf0c1"; label: "download links"; view: "install-download" }
        ListElement { icon: "\uf0c0"; label: "other (pip / cargo / go)"; view: "install-other" }
    }

    ListModel {
        id: updateMenuModel
        ListElement { icon: "\uf085"; label: "Update OS"; action: "os-update" }
        ListElement { icon: "\uf021"; label: "Update Packages"; action: "pkg-update" }
    }

    ListModel {
        id: updatOsMenuModel
        ListElement { icon: "\uf085"; label: "Upgrade OS version"; action: "os-upgrade-version" }
        ListElement { icon: "\uf021"; label: "Update OS and all packages"; action: "os-update-all" }
    }

    ListModel {
        id: updatPkgMenuModel
        ListElement { icon: "\uf019"; label: "Update catalog"; action: "pkg-refresh" }
        ListElement { icon: "\uf021"; label: "Install updates (upgrade all)"; action: "pkg-upgrade-all" }
        ListElement { icon: "\uf187"; label: "Update a specific package"; action: "pkg-upgrade-one" }
    }

    ListModel {
        id: keybindsModel
        ListElement { key: "SUPER + Space"; action: "Open launcher" }
        ListElement { key: "SUPER + Return"; action: "Open terminal" }
        ListElement { key: "SUPER + Q"; action: "Close window" }
        ListElement { key: "SUPER + F"; action: "Toggle fullscreen" }
        ListElement { key: "SUPER + 1-N"; action: "Switch workspace" }
    }

    ListModel {
        id: otherMgrsModel
        ListElement { name: "pip"; command: "pip install --user"; note: "Python packages" }
        ListElement { name: "cargo"; command: "cargo install"; note: "Rust binaries" }
        ListElement { name: "go"; command: "go install"; note: "Go modules (search & pick)" }
    }

    Process {
        id: appsProc
        command: ["sh", "-c", "for f in /usr/local/share/applications/*.desktop /home/$USER/.local/share/applications/*.desktop; do if [ -f \"$f\" ]; then n=$(grep -m1 '^Name=' \"$f\" | cut -d= -f2); e=$(grep -m1 '^Exec=' \"$f\" | cut -d= -f2); t=$(grep -m1 '^Terminal=' \"$f\" | cut -d= -f2); i=$(grep -m1 '^Icon=' \"$f\" | cut -d= -f2); if [ -n \"$n\" ] && [ -n \"$e\" ]; then printf '%s|%s|%s|%s\n' \"$n\" \"$e\" \"$t\" \"$i\"; fi; fi; done"]
        stdout: SplitParser {
            onRead: (line) => {
                var p = line.trim().split("|")
                if (p.length >= 2) {
                    var iconName = p[3] || ""
                    appsModel.append({ name: p[0], exec: p[1], terminal: p[2] === "true", icon: iconName, iconSrc: resolveIconPath(iconName) })
                }
            }
        }
        onRunningChanged: { if (!running) filterApps() }
    }
    Process {
        id: projectsProc
        command: ["sh", "-c", "ls -1 \"$HOME/code/\" 2>/dev/null | head -50"]
        stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v && v.charAt(0) !== ".") projectsListModel.append({ name: v }) } }
        onRunningChanged: { if (!running) rebuildProjectsList() }
    }
    Process {
        id: myFilesProc
        command: ["sh", "-c", "ls -1 \"$HOME/code/\" 2>/dev/null | head -100"]
        stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v && v.charAt(0) !== ".") myFilesModel.append({ name: v }) } }
        onRunningChanged: {
            if (!running) {
                myFilesModel.append({ name: "New Project...", action: "new", icon: "\uf067" })
                myFilesModel.append({ name: "Open ~/code Folder", action: "open-folder", icon: "\uf07b" })
                nav.sel = 0
            }
        }
    }
    Process {
        id: reposProc
        command: ["sh", "-c", "cd \"$HOME/code\" && for d in */; do d=${d%/}; if [ -d \"$d/.git\" ]; then cd \"$d\"; br=$(git branch --show-current 2>/dev/null || echo detached); mod=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' '); last=$(git log -1 --pretty=format:'%s|%cr' 2>/dev/null || echo 'no-commits|'); cd ..; printf '%s|%s|%s|%s\n' \"$d\" \"$br\" \"$mod\" \"$last\"; fi; done"]
        stdout: SplitParser { onRead: (line) => { var p = line.trim().split("|"); if (p.length >= 4) reposListModel.append({ name: p[0], branch: p[1], dirty: p[2], lastCommit: p[3] || "", lastAge: p[4] || "" }) } }
    }
    Process {
        id: tmuxProc
        command: ["sh", "-c", "tmux list-sessions -F '#{session_name}|#{session_windows}|#{session_attached}|#{session_path}' 2>/dev/null || echo ''"]
        stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (!v) return; var p = v.split("|"); if (p.length >= 3) tmuxListModel.append({ name: p[0], windows: p[1], attached: p[2] === "1", path: p[3] || "" }) } }
    }
    Process {
        id: sshProc
        command: ["sh", "-c", "if [ -f ~/.ssh/config ]; then awk '/^Host / {host=$2} /^[[:space:]]+HostName/ {hn=$2} /^[[:space:]]+User/ {u=$2} /^[[:space:]]+Port/ {pt=$2} /^$/ {if (host!=\"\" && host != \"*\") print host \"|\" hn \"|\" u \"|\" pt; host=\"\"; hn=\"\"; u=\"\"; pt=\"\"} END {if (host!=\"\" && host != \"*\") print host \"|\" hn \"|\" u \"|\" pt}' ~/.ssh/config; fi"]
        stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (!v) return; var p = v.split("|"); if (p.length >= 1) sshListModel.append({ host: p[0], hostname: p[1] || p[0], user: p[2] || "", port: p[3] || "22" }) } }
    }
    Process {
        id: shellHistoryProc
        command: ["sh", "-c", "for f in ~/.zsh_history ~/.bash_history ~/.local/share/fish/fish_history; do if [ -f \"$f\" ]; then tail -300 \"$f\" | sed 's/^: [0-9]*:[0-9]*;//' | sed 's/^- cmd: //' | grep -v '^$' | grep -v '^#'; fi; done | tac | awk '!seen[$0]++' | head -200"]
        stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) historyListModel.append({ kind: "shell", content: v }) } }
    }
    Process {
        id: clipboardProc
        command: ["sh", "-c", "if command -v cliphist >/dev/null 2>&1; then cliphist list 2>/dev/null | head -50; fi"]
        stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) { var c = v; if (c.indexOf("\t") >= 0) c = c.substring(c.indexOf("\t") + 1); if (c.length > 200) c = c.substring(0, 200); historyListModel.append({ kind: "clipboard", content: c, original: v }) } } }
    }
    Process {
        id: portOwnerProc
        command: ["sh", "-c", "echo"]
        stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) { var p = v.split("|"); if (p.length >= 4) globalSearchModel.append({ type: "port-owner", title: p[3] + " (pid " + p[1] + ") on :" + p[0], port: p[0], pid: p[1], procName: p[3], icon: "\uf085" }) } } }
        onRunningChanged: { if (!running) { if (globalSearchModel.count === 0) globalSearchModel.append({ type: "web", title: "Search the web for: " + nav.search, icon: "\uf0ac" }); nav.sel = 0 } }
    }
    Process {
        id: killByNameProc
        command: ["sh", "-c", "echo"]
        stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) { var p = v.split("|"); if (p.length >= 3) globalSearchModel.append({ type: "kill-proc", title: "Kill pid " + p[0] + " — " + p[2], pid: p[0], mem: p[1], procName: p[2], icon: "\uf12d" }) } } }
    }
    Process {
        id: scriptsScanProc
        command: ["sh", "-c", "echo"]
        stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (!v) return; var p = v.split("|"); if (p.length >= 3) scriptsListModel.append({ name: p[0], source: p[1], command: p[2] }) } }
        onRunningChanged: { if (!running) { if (scriptsListModel.count === 0) scriptsListModel.append({ name: "No runnable scripts detected", source: "", command: "" }); nav.sel = 0 } }
    }
    Process {
        id: settingsLoadProc
        command: ["sh", "-c", "cat \"$HOME/.local/share/quickshell/settings.json\" 2>/dev/null || echo '{}'"]
        property string buffer: ""
        stdout: SplitParser { onRead: (line) => { settingsLoadProc.buffer += line + "\n" } }
        onRunningChanged: {
            if (!running) {
                var data = settingsLoadProc.buffer; settingsLoadProc.buffer = ""
                if (data) {
                    try {
                        var p = JSON.parse(data)
                        if (p && typeof p === "object") {
                            if (p.editor) settingsState.editor = String(p.editor)
                            if (p.terminal) settingsState.terminal = String(p.terminal)
                            if (p.browser) settingsState.browser = String(p.browser)
                            if (p.fileManager) settingsState.fileManager = String(p.fileManager)
                            if (p.shell) settingsState.shell = String(p.shell)
                            if (p.customShell) settingsState.customShell = String(p.customShell)
                            if (p.pin) settingsState.pin = String(p.pin)
                            if (p.fileAssoc && typeof p.fileAssoc === "object") settingsState.fileAssoc = p.fileAssoc
                            if (p.fontSans) theme.fontSans = String(p.fontSans)
                            if (p.fontMono) theme.fontMono = String(p.fontMono)
                        }
                    } catch (e) {}
                }
                if (!settingsState.pin) { nav.view = "pin-setup"; nav.pinValue = ""; Qt.callLater(function() { if (pinField) { pinField.text = ""; pinField.forceActiveFocus() } }) }
            }
        }
    }
    Process { id: osVersionProc; command: ["sh", "-c", "freebsd-version -k 2>/dev/null || uname -r"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) sysState.osVersion = v } } }
    Process {
        id: fileSearchProc
        property string tag: ""; property var buffer: []
        command: ["sh", "-c", "echo"]
        stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) fileSearchProc.buffer.push(v) } }
        onRunningChanged: { if (!running) { if (fileSearchProc.tag === nav.search && nav.view === "main" && nav.search !== "") { nav.fileResults = fileSearchProc.buffer.slice(); performGlobalSearch() } fileSearchProc.buffer = [] } }
    }
    Timer {
        id: fileSearchDebounce; interval: 350; repeat: false
        onTriggered: {
            if (nav.view !== "main") return
            var q = nav.search.trim(); if (q.length < 3) { nav.fileResults = []; return }
            var safe = q.replace(/[^a-zA-Z0-9._-]/g, ""); if (safe.length < 3) return
            if (fileSearchProc.running) return
            fileSearchProc.tag = nav.search; fileSearchProc.buffer = []
            fileSearchProc.command = ["sh", "-c", "cd \"$HOME\" && find . -maxdepth 5 -type f -not -path '*/node_modules/*' -not -path '*/.cache/*' -not -path '*/target/*' -not -path '*/.git/*' -not -path '*/venv/*' -not -path '*/.venv/*' -not -path '*/__pycache__/*' -iname \"*" + safe + "*\" 2>/dev/null | head -20"]
            fileSearchProc.running = true
        }
    }
    Process {
        id: pkgsInstalledProc; command: ["pkg", "query", "-a", "%n|%v"]
        stdout: SplitParser { onRead: (line) => { var p = line.trim().split("|"); if (p.length >= 2) pkgsInstalledModel.append({ name: p[0], version: p[1] }) } }
        onRunningChanged: { if (!running) filterInstalledPkgs() }
    }
    Process {
        id: pkgSearchProc; command: ["pkg", "search", "-q"]
        stdout: SplitParser { onRead: (line) => { var t = line.trim(); if (!t) return; var i = t.lastIndexOf("-"); if (i > 0) pkgsSearchModel.append({ name: t.substring(0, i), version: t.substring(i + 1) }); else pkgsSearchModel.append({ name: t, version: "" }) } }
        onRunningChanged: { if (!running) filterSearchPkgs() }
    }
    Timer {
        id: pkgDebounce; interval: 300; repeat: false
        onTriggered: {
            if (nav.view === "install-pkg") {
                pkgsSearchModel.clear()
                if (nav.search.length >= 2) { pkgSearchProc.command = ["pkg", "search", "-q", nav.search]; pkgSearchProc.running = true }
                else filterSearchPkgs()
            }
        }
    }
    Process {
        id: mgrSearchProc; command: ["sh", "-c", "echo"]; property string query: ""
        stdout: SplitParser {
            onRead: (line) => {
                var t = line.trim(); if (!t) return
                var name = "", ver = "", desc = ""
                var ql = mgrSearchProc.query.toLowerCase()
                if (pkgMgr.name === "pip") { var pm = t.match(/^([A-Za-z0-9_.-]+)$/); if (pm) name = pm[1] }
                else if (pkgMgr.name === "cargo") { var m = t.match(/^([a-zA-Z0-9_-]+)\s*=\s*"([^"]+)"\s*#\s*(.+)$/); if (m) { name = m[1]; ver = m[2]; desc = m[3] } }
                else if (pkgMgr.name === "go") { var gm = t.match(/^([a-zA-Z0-9._\/-]+)$/); if (gm) name = gm[1] }
                if (!name) return
                if (ql.length > 0 && name.toLowerCase().indexOf(ql) === -1 && desc.toLowerCase().indexOf(ql) === -1) return
                pkgMgrModel.append({ name: name, version: ver, note: desc })
            }
        }
    }
    Timer {
        id: mgrDebounce; interval: 400; repeat: false
        onTriggered: {
            if (nav.view !== "install-mgr" || !pkgMgr.name) return
            pkgMgrModel.clear()
            if (nav.search.length >= 2) {
                mgrSearchProc.query = nav.search
                var cmd = ""
                if (pkgMgr.name === "pip") cmd = ["sh", "-c", "curl -s --max-time 5 -G --data-urlencode \"q=$1\" https://pypi.org/search/ | grep -oE 'package-snippet__name\">[^<]+' | sed 's/.*\">//' | awk '!seen[$0]++' | head -25", "_", nav.search]
                else if (pkgMgr.name === "cargo") cmd = ["sh", "-c", "cargo search \"$1\" --limit 30 2>/dev/null", "_", nav.search]
                else if (pkgMgr.name === "go") cmd = ["sh", "-c", "curl -s --max-time 5 -G --data-urlencode \"q=$1\" --data-urlencode \"m=package\" \"https://pkg.go.dev/search\" | grep -oE 'href=\"/[a-zA-Z0-9._/-]+@[a-zA-Z0-9._-]+\"' | sed 's|href=\"/||;s|\"||g' | awk -F@ '{print $1}' | awk '!seen[$0]++' | head -25", "_", nav.search]
                if (cmd !== "") { mgrSearchProc.command = cmd; mgrSearchProc.running = true }
            }
        }
    }
    Process {
        id: portsProc; command: ["find", "/usr/ports", "-maxdepth", "2", "-mindepth", "2", "-type", "d", "-print"]
        stdout: SplitParser { onRead: (line) => { var t = line.trim(); if (!t) return; var p = t.replace("/usr/ports/", ""); var parts = p.split("/"); if (parts.length >= 2) portsModel.append({ path: p, name: parts[parts.length - 1] }) } }
        onRunningChanged: { if (!running) { nav.portsLoaded = true; nav.portsLoading = false; filterPorts() } }
    }
    Process {
        id: netSampleProc; command: ["sh", "-c", "echo"]
        stdout: SplitParser {
            onRead: (line) => {
                var p = line.trim().split(/\s+/); if (p.length < 2) return
                var rx = parseFloat(p[0]) || 0, tx = parseFloat(p[1]) || 0
                var now = Date.now()
                if (netState.lastRx >= 0 && netState.lastSample > 0) {
                    var dt = (now - netState.lastSample) / 1000
                    if (dt > 0.1) { netState.rxSpeed = Math.max(0, (rx - netState.lastRx) / dt); netState.txSpeed = Math.max(0, (tx - netState.lastTx) / dt) }
                }
                netState.rxTotal = rx; netState.txTotal = tx
                netState.lastRx = rx; netState.lastTx = tx; netState.lastSample = now
                var rh = netState.rxHistory; rh.push(netState.rxSpeed); if (rh.length > 40) rh.shift()
                var th = netState.txHistory; th.push(netState.txSpeed); if (th.length > 40) th.shift()
                netState.rxHistory = rh; netState.txHistory = th
            }
        }
    }
    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { if (netState.iface !== "—" && netState.iface !== "") { netSampleProc.command = ["sh", "-c", "netstat -ibn | awk -v iface='" + netState.iface + "' '$1 == iface {print $8, $11; exit}'"]; netSampleProc.running = true } }
    }
    Process {
        id: ifaceProc; command: ["sh", "-c", "route -n get default 2>/dev/null | grep 'interface:' | cut -d: -f2 | tr -d ' '"]
        stdout: SplitParser {
            onRead: (line) => {
                var v = line.trim()
                if (v && v !== netState.iface) {
                    netState.iface = v
                    ipProc.command = ["sh", "-c", "ifconfig " + v + " | grep 'inet ' | head -1 | cut -d ' ' -f2"]; ipProc.running = true
                    macProc.command = ["sh", "-c", "ifconfig " + v + " | grep 'ether' | head -1 | cut -d ' ' -f2"]; macProc.running = true
                    mtuProc.command = ["sh", "-c", "ifconfig " + v + " | grep 'mtu' | head -1 | sed 's/.*mtu //' | cut -d ' ' -f1"]; mtuProc.running = true
                    ipv6Proc.command = ["sh", "-c", "ifconfig " + v + " | grep 'inet6' | grep -v 'fe80' | head -1 | cut -d ' ' -f2"]; ipv6Proc.running = true
                    linkProc.command = ["sh", "-c", "ifconfig " + v + " | grep 'status:' | head -1 | cut -d ' ' -f2"]; linkProc.running = true
                }
            }
        }
    }
    Process { id: ipProc; command: ["sh", "-c", "echo"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.ip = v } } }
    Process { id: macProc; command: ["sh", "-c", "echo"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.mac = v } } }
    Process { id: gwProc; command: ["sh", "-c", "netstat -rn | grep '^default' | head -1 | cut -d ' ' -f2"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.gw = v } } }
    Process { id: dnsProc; command: ["sh", "-c", "grep 'nameserver' /etc/resolv.conf | head -1 | cut -d ' ' -f2"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.dns = v } } }
    Process { id: pingProc; command: ["sh", "-c", "ping -c 1 -t 2 1.1.1.1 | grep 'time=' | head -1 | sed 's/.*time=//' | sed 's/ ms//'"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.ping = v + " ms" } } }
    Process { id: pubIpProc; command: ["curl", "-s", "--max-time", "3", "https://ifconfig.me"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.publicIp = v } } }
    Process { id: mtuProc; command: ["sh", "-c", "echo"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.mtu = v } } }
    Process { id: ipv6Proc; command: ["sh", "-c", "echo"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.ipv6 = v } } }
    Process { id: linkProc; command: ["sh", "-c", "echo"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.linkState = v } } }
    Process { id: connProc; command: ["sh", "-c", "sockstat -4 2>/dev/null | tail -n +2 | wc -l | tr -d ' '"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.connections = v + " sockets" } } }
    Process { id: routesProc; command: ["sh", "-c", "netstat -rn 2>/dev/null | grep -v '^Routing' | grep -v '^Destination' | wc -l | tr -d ' '"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.routes = v + " routes" } } }
    Process { id: tcpEstProc; command: ["sh", "-c", "netstat -an -p tcp 2>/dev/null | grep -c ESTABLISHED || echo 0"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.tcpEstablished = v } } }
    Process { id: tcpListProc; command: ["sh", "-c", "netstat -an -p tcp 2>/dev/null | grep -c LISTEN || echo 0"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.tcpListen = v } } }
    Process { id: tcpTwProc; command: ["sh", "-c", "netstat -an -p tcp 2>/dev/null | grep -c TIME_WAIT || echo 0"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.tcpTimeWait = v } } }
    Process { id: lossProc; command: ["sh", "-c", "ping -c 5 -t 2 1.1.1.1 2>/dev/null | grep -oE '[0-9]+(\\.[0-9]+)?% packet loss' | head -1 || echo '0%'"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) netState.packetLoss = v } } }
    Timer {
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { ifaceProc.running = true; gwProc.running = true; dnsProc.running = true; pingProc.running = true; pubIpProc.running = true; connProc.running = true; routesProc.running = true; tcpEstProc.running = true; tcpListProc.running = true; tcpTwProc.running = true; lossProc.running = true }
    }
    Process { id: osProc; command: ["uname", "-sr"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) sysState.os = v } } }
    Process { id: kernelProc; command: ["uname", "-r"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) sysState.kernel = v } } }
    Process { id: archProc; command: ["uname", "-m"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) sysState.arch = v } } }
    Process { id: hostProc; command: ["hostname"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) sysState.host = v } } }
    Process { id: userProc; command: ["sh", "-c", "echo $USER"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) sysState.user = v } } }
    Process { id: cpuProc; command: ["sysctl", "-n", "hw.model"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) sysState.cpu = v } } }
    Process { id: coresProc; command: ["sysctl", "-n", "hw.ncpu"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) sysState.cores = v } } }
    Process { id: shellProc; command: ["sh", "-c", "echo $SHELL"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) sysState.shell = v } } }
    Process { id: homeProc; command: ["sh", "-c", "echo $HOME"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) sysState.home = v } } }
    Process { id: tzProc; command: ["sh", "-c", "date +%Z"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) sysState.tz = v } } }
    Process { id: procsProc; command: ["sh", "-c", "ps -ax -o pid= | wc -l"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) sysState.procs = v } } }
    Process { id: uptimeProc; command: ["sh", "-c", "uptime | sed 's/.*up //' | sed 's/,.*//'"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) sysState.uptime = v } } }
    Process {
        id: memProc; command: ["sysctl", "-n", "hw.physmem"]
        stdout: SplitParser { onRead: (line) => { var b = parseInt(line.trim()); if (b > 0) { sysState.mem = (b / 1073741824).toFixed(1) + " GB"; sysState.memTotal = (b / 1073741824).toFixed(1) + " GB" } } }
    }
    Process {
        id: diskProc; command: ["sh", "-c", "df -k /"]
        stdout: SplitParser {
            onRead: (line) => {
                var p = line.trim().split(/\s+/)
                if (p.length >= 4 && p[0] !== "Filesystem") {
                    var total = (parseInt(p[1]) / 1048576).toFixed(0), used = (parseInt(p[2]) / 1048576).toFixed(0)
                    sysState.diskTotal = total + " GB"; sysState.diskUsed = used + " GB"; sysState.disk = used + " / " + total + " GB"
                }
            }
        }
    }
    Process {
        id: loadProc; command: ["sysctl", "-n", "vm.loadavg"]
        stdout: SplitParser { onRead: (line) => { var p = line.trim().replace(/[{}]/g, "").trim().split(/\s+/); if (p.length >= 3) { sysState.load = p[0] + "  " + p[1] + "  " + p[2]; sysState.load1 = p[0]; sysState.load5 = p[1]; sysState.load15 = p[2] } } }
    }
    Process {
        id: bootProc; command: ["sysctl", "-n", "kern.boottime"]
        stdout: SplitParser { onRead: (line) => { var m = line.match(/sec\s*=\s*(\d+)/); if (m) sysState.bootTime = Qt.formatDateTime(new Date(parseInt(m[1]) * 1000), "ddd d MMM HH:mm") } }
    }
    Process { id: cpuFreqProc; command: ["sysctl", "-n", "dev.cpu.0.freq"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v && v !== "0" && v !== "") sysState.cpuFreq = v + " MHz" } } }
    Process {
        id: cpuUsageProc; command: ["sh", "-c", "vmstat 1 2"]
        stdout: SplitParser { onRead: (line) => { var p = line.trim().split(/\s+/); if (p.length > 0) { var idle = parseFloat(p[p.length - 1]); if (!isNaN(idle) && idle >= 0 && idle <= 100) sysState.cpuUsage = (100 - idle).toFixed(0) + "%" } } }
    }
    Process {
        id: memFreeProc; command: ["sysctl", "-n", "vm.stats.vm.v_free_count hw.pagesize"]
        stdout: SplitParser { onRead: (line) => { var p = line.trim().split(/\s+/); if (p.length >= 2) { var pages = parseInt(p[0]) || 0, psize = parseInt(p[1]) || 4096, free = pages * psize / 1073741824; sysState.memFree = free.toFixed(1) + " GB"; var total = parseFloat((sysState.memTotal || "0").replace(" GB", "")) || 0; if (total > 0) sysState.memUsed = (total - free).toFixed(1) + " GB" } } }
    }
    Process {
        id: swapProc; command: ["swapinfo", "-m"]
        stdout: SplitParser { onRead: (line) => { var p = line.trim().split(/\s+/); if (p.length >= 4 && p[0] === "Total") { sysState.swapTotal = p[1] + " MB"; sysState.swapUsed = p[2] + " MB" } } }
    }
    Timer {
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            osProc.running = true; kernelProc.running = true; archProc.running = true
            hostProc.running = true; userProc.running = true; uptimeProc.running = true
            cpuProc.running = true; coresProc.running = true; memProc.running = true
            diskProc.running = true; loadProc.running = true; shellProc.running = true
            homeProc.running = true; tzProc.running = true; procsProc.running = true
            bootProc.running = true; cpuFreqProc.running = true; cpuUsageProc.running = true
            memFreeProc.running = true; swapProc.running = true; osVersionProc.running = true
        }
    }
    Process { id: browsersProc; command: ["sh", "-c", "for b in dillo firefox chromium brave google-chrome qutebrowser; do if command -v $b >/dev/null 2>&1; then echo $b; fi; done"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) browserListModel.append({ name: v, exec: v }) } } }
    Process { id: terminalsProc; command: ["sh", "-c", "for t in foot alacritty kitty wezterm konsole; do if command -v $t >/dev/null 2>&1; then echo $t; fi; done"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) terminalListModel.append({ name: v, exec: v }) } } }
    Process { id: editorsProc; command: ["sh", "-c", "for e in nvim vim emacs nano micro helix; do if command -v $e >/dev/null 2>&1; then echo $e; fi; done"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) editorListModel.append({ name: v, exec: v }) } } }
    Process { id: fileManagersProc; command: ["sh", "-c", "for f in thunar nautilus dolphin pcmanfm nnn ranger; do if command -v $f >/dev/null 2>&1; then echo $f; fi; done"]; stdout: SplitParser { onRead: (line) => { var v = line.trim(); if (v) fileMgrListModel.append({ name: v, exec: v }) } } }

    function filterApps() {
        filteredAppsModel.clear(); var q = nav.search.toLowerCase()
        for (var i = 0; i < appsModel.count; i++) { var a = appsModel.get(i); if (q === "" || a.name.toLowerCase().indexOf(q) !== -1) filteredAppsModel.append(a) }
        if (q !== "" && filteredAppsModel.count === 0) appendFallbacks(filteredAppsModel)
        nav.sel = 0
    }
    function filterThemes() { filteredThemesModel.clear(); var q = nav.search.toLowerCase(); for (var i = 0; i < themesModel.count; i++) { var t = themesModel.get(i); if (q === "" || t.name.toLowerCase().indexOf(q) !== -1) filteredThemesModel.append(t) } nav.sel = 0 }
    function filterBgs() { filteredBgsModel.clear(); var q = nav.search.toLowerCase(); for (var i = 0; i < bgsModel.count; i++) { var b = bgsModel.get(i); if (q === "" || b.name.toLowerCase().indexOf(q) !== -1) filteredBgsModel.append(b) } nav.sel = 0 }
    function filterSearchPkgs() { filteredPkgsSearchModel.clear(); var q = nav.search.toLowerCase(); for (var i = 0; i < pkgsSearchModel.count; i++) { var p = pkgsSearchModel.get(i); if (q === "" || p.name.toLowerCase().indexOf(q) !== -1) filteredPkgsSearchModel.append(p) } nav.sel = 0 }
    function filterInstalledPkgs() { filteredPkgsInstalledModel.clear(); var q = nav.search.toLowerCase(); for (var i = 0; i < pkgsInstalledModel.count; i++) { var p = pkgsInstalledModel.get(i); if (q === "" || p.name.toLowerCase().indexOf(q) !== -1) filteredPkgsInstalledModel.append(p) } nav.sel = 0 }
    function filterPorts() { filteredPortsModel.clear(); var q = nav.search.toLowerCase(); for (var i = 0; i < portsModel.count; i++) { var p = portsModel.get(i); if (q === "" || p.name.toLowerCase().indexOf(q) !== -1) filteredPortsModel.append(p) } nav.sel = 0 }
    function filterFontFamilies() {
        filteredFontFamiliesModel.clear()
        var fams = Qt.fontFamilies()
        var q = nav.search.toLowerCase()
        for (var i = 0; i < fams.length; i++) { var f = fams[i]; if (q === "" || f.toLowerCase().indexOf(q) !== -1) filteredFontFamiliesModel.append({ family: f }) }
        nav.sel = 0
    }
    function rebuildProjectsList() {
        projectsMenuModel.clear()
        projectsMenuModel.append({ name: "Dev Tools", icon: "\uf0ad", action: "devtools", desc: "Git, SSH, Tmux, Infra, utilities" })
        projectsMenuModel.append({ name: "My Files", icon: "\uf07b", action: "myfiles", desc: "New project, existing projects, ~/code" })
        var q = nav.search.toLowerCase()
        for (var i = 0; i < projectsListModel.count; i++) { var p = projectsListModel.get(i); if (q === "" || p.name.toLowerCase().indexOf(q) !== -1) projectsMenuModel.append({ name: p.name, icon: "\uf121", action: "open", desc: "" }) }
        nav.sel = 0
    }
    function rebuildMyFiles() { myFilesModel.clear(); myFilesProc.running = true }
    function appendFallbacks(model) {
        model.append({ type: "web", title: "Search the web for: " + nav.search, icon: "\uf0ac" })
        model.append({ type: "terminal", title: "Run in terminal: " + nav.search, icon: "\uf120" })
    }
    function performGlobalSearch() {
        globalSearchModel.clear()
        var q = nav.search.toLowerCase().trim(); if (q === "") return
        var smart = detectSmartQuery(nav.search)
        if (smart) {
            globalSearchModel.append({ type: "exec-smart", title: "Run: " + smart.command, subtitle: "Execute in terminal · " + smart.label, command: smart.command, icon: "\uf120" })
            globalSearchModel.append({ type: "explain-smart", title: "Explain: " + smart.command, subtitle: "Open on explainshell.com", command: smart.command, icon: "\uf0ac" })
        }
        var util = parseUtility(nav.search)
        if (util) globalSearchModel.append(util)
        var mr = tryEvalMath(nav.search); if (mr !== null && !util) globalSearchModel.append({ type: "calc", title: nav.search + " = " + mr, result: String(mr), icon: "\uf1ec" })
        if (looksLikeUrl(nav.search) && !util) globalSearchModel.append({ type: "url", title: "Open: " + nav.search, icon: "\uf0ac" })
        for (var i = 0; i < mainMenuModel.count; i++) { var m = mainMenuModel.get(i); if (m.label.toLowerCase().indexOf(q) !== -1) globalSearchModel.append({ type: "nav", title: m.label, view: m.action, icon: m.icon }) }
        for (var i = 0; i < styleMenuModel.count; i++) { var m = styleMenuModel.get(i); if (m.label.toLowerCase().indexOf(q) !== -1) globalSearchModel.append({ type: "nav", title: m.label, view: m.view, icon: m.icon }) }
        for (var i = 0; i < setupMenuModel.count; i++) { var m = setupMenuModel.get(i); if (m.label.toLowerCase().indexOf(q) !== -1) globalSearchModel.append({ type: "nav", title: m.label, view: m.view, icon: m.icon }) }
        for (var i = 0; i < installMenuModel.count; i++) { var m = installMenuModel.get(i); if (m.label.toLowerCase().indexOf(q) !== -1) globalSearchModel.append({ type: "nav", title: m.label, view: m.view, icon: m.icon }) }
        for (var i = 0; i < updateMenuModel.count; i++) { var m = updateMenuModel.get(i); if (m.label.toLowerCase().indexOf(q) !== -1) globalSearchModel.append({ type: "nav", title: m.label, view: m.view || ("update::" + m.action), icon: m.icon }) }
        for (var i = 0; i < powerMenuModel.count; i++) { var m = powerMenuModel.get(i); if (m.label.toLowerCase().indexOf(q) !== -1) globalSearchModel.append({ type: "power", title: m.label, action: m.action, icon: m.icon }) }
        for (var i = 0; i < actionsMenuModel.count; i++) { var m = actionsMenuModel.get(i); if (m.label.toLowerCase().indexOf(q) !== -1) globalSearchModel.append({ type: "action", title: m.label, action: m.action, icon: m.icon }) }
        for (var i = 0; i < systemMenuModel.count; i++) { var m = systemMenuModel.get(i); if (m.label.toLowerCase().indexOf(q) !== -1) globalSearchModel.append({ type: "sysaction", title: m.label, action: m.action, icon: m.icon }) }
        for (var i = 0; i < appsModel.count; i++) { var a = appsModel.get(i); if (a.name.toLowerCase().indexOf(q) !== -1) globalSearchModel.append({ type: "app", title: a.name, exec: a.exec, terminal: a.terminal, icon: a.icon, iconSrc: a.iconSrc }) }
        for (var i = 0; i < themesModel.count; i++) { var t = themesModel.get(i); if (t.name.toLowerCase().indexOf(q) !== -1) globalSearchModel.append({ type: "theme", title: t.name, bg: t.bg, fg: t.fg, accent: t.accent }) }
        for (var i = 0; i < projectsListModel.count; i++) { var p = projectsListModel.get(i); if (p.name.toLowerCase().indexOf(q) !== -1) globalSearchModel.append({ type: "project", title: p.name, icon: "\uf121" }) }
        for (var i = 0; i < nav.fileResults.length; i++) { var fp = nav.fileResults[i]; if (fp.toLowerCase().indexOf(q) !== -1) globalSearchModel.append({ type: "file", title: fp, icon: "\uf15b" }) }
        if (globalSearchModel.count === 0) appendFallbacks(globalSearchModel)
        nav.sel = 0
    }

    function applyTheme(t) {
        if (!t) return
        theme.bg = t.bg; theme.fg = t.fg; theme.accent = t.accent
        var c = Qt.color(t.bg), isLight = (c.r * 0.299 + c.g * 0.587 + c.b * 0.114) > 0.5
        if (isLight) {
            theme.bgCard = Qt.darker(t.bg, 1.05); theme.bgHover = Qt.darker(t.bg, 1.12)
            theme.border = Qt.darker(t.bg, 1.2); theme.borderLight = Qt.darker(t.bg, 1.35)
            theme.fgMuted = Qt.darker(t.fg, 1.5); theme.fgFaint = Qt.darker(t.fg, 2.0)
        } else {
            theme.bgCard = Qt.lighter(t.bg, 1.18); theme.bgHover = Qt.lighter(t.bg, 1.35)
            theme.border = Qt.lighter(t.bg, 1.25); theme.borderLight = Qt.lighter(t.bg, 1.45)
            theme.fgMuted = Qt.lighter(t.fg, 1.5); theme.fgFaint = Qt.lighter(t.fg, 2.5)
        }
    }
    function setWallpaper(url) { if (url) Quickshell.execDetached(["sh", "-c", "curl -sL '" + url + "' -o /tmp/qs_bg.jpg && swaymsg output '*' bg /tmp/qs_bg.jpg fill"]) }
    function launchApp(exec, isTerm) {
        if (!exec) return
        if (isTerm) { spawnInTerminal(exec); nav.launcherVisible = false }
        else { Quickshell.execDetached(["sh", "-c", exec + " &"]); nav.launcherVisible = false }
    }
    function openCodeFolder() {
        var fm = currentFileManager()
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$HOME/code\" && if command -v " + fm + " >/dev/null 2>&1; then " + fm + " \"$HOME/code\" >/dev/null 2>&1 & else xdg-open \"$HOME/code\" >/dev/null 2>&1 & fi"])
        nav.launcherVisible = false
    }
    function saveSettings() {
        var data = JSON.stringify({ editor: settingsState.editor, terminal: settingsState.terminal, browser: settingsState.browser, fileManager: settingsState.fileManager, shell: settingsState.shell, customShell: settingsState.customShell, pin: settingsState.pin, fileAssoc: settingsState.fileAssoc, fontSans: theme.fontSans, fontMono: theme.fontMono })
        var esc = data.replace(/'/g, "'\\''")
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$HOME/.local/share/quickshell\" && printf '%s' '" + esc + "' > \"$HOME/.local/share/quickshell/settings.json\""])
    }
    function promptSetting(key) {
        var labels = { editor: "Set default editor", terminal: "Set default terminal", browser: "Set default browser", fileManager: "Set file manager", shell: "Set default shell", customShell: "Set custom shell", pin: "Set password (PIN)" }
        nav.inputPrompt = labels[key] || ("Set " + key)
        nav.inputValue = (key === "editor") ? settingsState.editor : (key === "terminal") ? settingsState.terminal : (key === "browser") ? settingsState.browser : (key === "fileManager") ? settingsState.fileManager : (key === "shell") ? settingsState.shell : (key === "customShell") ? settingsState.customShell : ""
        if (key === "pin") nav.inputValue = ""
        nav.inputContext = "setting:" + key
        nav.view = "project-input"
        Qt.callLater(function() { if (inputField) inputField.forceActiveFocus() })
    }
    function promptAssoc(ext) { nav.inputPrompt = "Default app for ." + ext; nav.inputValue = assocFor(ext); nav.inputContext = "assoc:" + ext; nav.view = "project-input"; Qt.callLater(function() { if (inputField) inputField.forceActiveFocus() }) }
    function promptTool(prompt, template) { nav.inputPrompt = prompt; nav.inputTemplate = template; nav.inputValue = ""; nav.inputContext = "tool"; nav.view = "project-input"; Qt.callLater(function() { if (inputField) inputField.forceActiveFocus() }) }
    function promptPinForPrivileged(action) { nav.pendingPrivileged = action; nav.pinValue = ""; nav.view = "pin-verify"; Qt.callLater(function() { if (pinVerifyField) { pinVerifyField.text = ""; pinVerifyField.forceActiveFocus() } }) }

    function runPrivileged(cmd) {
        var escaped = cmd.replace(/'/g, "'\\''")
        var script =
            "if command -v doas >/dev/null 2>&1; then PRI=doas; " +
            "elif command -v sudo >/dev/null 2>&1; then PRI=sudo; " +
            "else echo 'Neither doas nor sudo found.'; echo 'Install doas: pkg install doas'; echo; echo 'Press Enter to close'; read x; exit 1; fi; " +
            "$PRI sh -c '" + escaped + "'; rc=$?; " +
            "if [ $rc -ne 0 ]; then " +
            "  echo; echo '--- FAILED (exit '$rc') ---'; " +
            "  echo 'Check /usr/local/etc/doas.conf'; " +
            "fi; " +
            "echo; echo 'Press Enter to close'; read x"
        spawnInTerminal(script)
        nav.launcherVisible = false
    }
    function executePrivilegedAction(action) {
        if (action === "lock") Quickshell.execDetached(["sh", "-c", "swaylock -f -c 000000"])
        else if (action === "logout") Quickshell.execDetached(["sh", "-c", "swaymsg exit"])
        else if (action === "suspend") runPrivileged("acpiconf -s 3")
        else if (action === "reboot") runPrivileged("shutdown -r now")
        else if (action === "poweroff") runPrivileged("shutdown -p now")
        nav.pendingPrivileged = ""
    }
    function installPkg(name) {
        if (!name) return
        var n = name.replace(/'/g, "'\\''")
        var script = "if command -v doas >/dev/null 2>&1; then PRI=doas; elif command -v sudo >/dev/null 2>&1; then PRI=sudo; else echo 'No doas/sudo'; read x; exit 1; fi; $PRI pkg install -y '" + n + "'; rc=$?; if [ $rc -ne 0 ]; then echo; echo 'pkg install failed (exit '$rc')'; fi; echo; echo 'Press Enter to close'; read x"
        spawnInTerminal(script)
        nav.launcherVisible = false
    }
    function upgradePkg(name) {
        if (!name) return
        var n = name.replace(/'/g, "'\\''")
        var script = "if command -v doas >/dev/null 2>&1; then PRI=doas; elif command -v sudo >/dev/null 2>&1; then PRI=sudo; else echo 'No doas/sudo'; read x; exit 1; fi; $PRI pkg upgrade -y '" + n + "'; rc=$?; if [ $rc -ne 0 ]; then echo; echo 'pkg upgrade failed (exit '$rc')'; fi; echo; echo 'Press Enter to close'; read x"
        spawnInTerminal(script)
        nav.launcherVisible = false
    }
    function updateSpecificPkg(name) {
        if (!name) return
        var n = name.replace(/'/g, "'\\''")
        var script = "if command -v doas >/dev/null 2>&1; then PRI=doas; elif command -v sudo >/dev/null 2>&1; then PRI=sudo; else echo 'No doas/sudo'; read x; exit 1; fi; pkgname='" + n + "'; origin=$(pkg query '%o' \"$pkgname\" 2>/dev/null); echo \"Package: $pkgname\"; echo \"Origin:  ${origin:-unknown}\"; echo; if [ -n \"$origin\" ] && [ -d \"/usr/ports/$origin\" ]; then echo 'Source: ports'; cd \"/usr/ports/$origin\" && $PRI make install clean; elif [ -d \"$HOME/code/$pkgname/.git\" ]; then echo 'Source: git'; cd \"$HOME/code/$pkgname\" && git pull; else echo 'Source: pkg'; $PRI pkg upgrade -y \"$pkgname\"; fi; rc=$?; if [ $rc -ne 0 ]; then echo; echo 'Update failed (exit '$rc')'; fi; echo; echo 'Press Enter to close'; read x"
        spawnInTerminal(script)
        nav.launcherVisible = false
    }
    function buildPort(path) {
        if (!path) return
        var script = "if command -v doas >/dev/null 2>&1; then PRI=doas; elif command -v sudo >/dev/null 2>&1; then PRI=sudo; else echo 'No doas/sudo'; read x; exit 1; fi; cd /usr/ports/" + path + " || { echo 'Port dir not found'; read x; exit 1; }; $PRI make install clean; rc=$?; if [ $rc -ne 0 ]; then echo; echo 'Port build failed (exit '$rc')'; fi; echo; echo 'Press Enter to close'; read x"
        spawnInTerminal(script)
        nav.launcherVisible = false
    }
    function cloneRepo(url) { if (!url) return; var name = url.split("/").pop().replace(".git", "") || "repo"; spawnInTerminal("mkdir -p ~/code/" + name + " && cd ~/code/" + name + " && git clone " + url + " .; rc=$?; if [ $rc -ne 0 ]; then echo; echo 'Clone failed'; fi; echo; echo 'Press Enter to close'; read x"); nav.launcherVisible = false }
    function downloadUrl(url) { if (!url) return; spawnInTerminal("mkdir -p ~/Downloads && cd ~/Downloads && curl -LO " + url + "; rc=$?; if [ $rc -ne 0 ]; then echo; echo 'Download failed'; fi; echo; echo 'Press Enter to close'; read x"); nav.launcherVisible = false }
    function installGoPkg(modulePath) {
        if (!modulePath) return
        var mod = modulePath.replace(/[^a-zA-Z0-9._\-\/@]/g, "")
        if (!mod) return
        if (mod.indexOf("@") === -1) mod = mod + "@latest"
        spawnInTerminal("cd ~; go install " + mod + "; rc=$?; if [ $rc -ne 0 ]; then echo; echo 'go install failed (exit '$rc')'; fi; echo; echo 'Press Enter to close'; read x")
        nav.launcherVisible = false
    }
    function installMgrPkg(name) {
        if (!name || !pkgMgr.name) return
        if (pkgMgr.name === "go") { installGoPkg(name); return }
        var cmd = ""
        if (pkgMgr.name === "pip") cmd = "pip install --user '" + name.replace(/'/g, "'\\''") + "'"
        else if (pkgMgr.name === "cargo") cmd = "cargo install '" + name.replace(/'/g, "'\\''") + "'"
        else return
        spawnInTerminal(cmd + "; rc=$?; if [ $rc -ne 0 ]; then echo; echo 'Install failed (exit '$rc')'; fi; echo; echo 'Press Enter to close'; read x")
        nav.launcherVisible = false
    }
    function createProject(name, lang) {
        if (!name || !name.trim()) return
        var safe = name.trim().replace(/[^a-zA-Z0-9_-]/g, "-").replace(/^[-]+|[-]+$/g, "")
        if (!safe) return
        var dir = "$HOME/code/" + safe
        var setup = "mkdir -p \"" + dir + "\" && cd \"" + dir + "\""
        if (lang === "Rust") setup += " && cargo init --vcs git --name " + safe + " -q"
        else if (lang === "Node") setup += " && git init -q && npm init -y >/dev/null 2>&1"
        else if (lang === "Go") setup += " && git init -q && go mod init " + safe + " >/dev/null 2>&1"
        else if (lang === "Python") setup += " && git init -q && touch main.py"
        else if (lang === "C") setup += " && git init -q && touch main.c"
        else setup += " && git init -q && touch README.md"
        spawnInTerminal(setup + " && ls -la; echo; echo 'Project created at ~/code/" + safe + "'; echo 'Press Enter to close'; read x")
        nav.launcherVisible = false
    }
    function openProjectDetail(name) { if (!name) return; nav.projectName = name; nav.view = "project-detail"; nav.sel = 0; nav.search = ""; launcherSearch.text = "" }
    function enterGitActions(repoName) { if (!repoName) return; nav.projectName = repoName; nav.view = "projects-devtools-gitactions"; nav.sel = 0; nav.search = ""; launcherSearch.text = ""; refocus() }
    function promptInput(prompt, template) { nav.inputPrompt = prompt; nav.inputTemplate = template; nav.inputValue = ""; nav.inputContext = "project"; nav.view = "project-input"; Qt.callLater(function() { if (inputField) inputField.forceActiveFocus() }) }
    function submitInput() {
        var v = nav.inputValue.trim(); if (!v) return
        if (nav.inputContext.indexOf("setting:") === 0) {
            var key = nav.inputContext.substring(8)
            if (key === "editor") settingsState.editor = v
            else if (key === "terminal") settingsState.terminal = v
            else if (key === "browser") settingsState.browser = v
            else if (key === "fileManager") settingsState.fileManager = v
            else if (key === "shell") settingsState.shell = v
            else if (key === "customShell") settingsState.customShell = v
            else if (key === "pin") settingsState.pin = v
            saveSettings(); nav.view = "projects-settings"; nav.sel = 0; nav.search = ""; launcherSearch.text = ""; refocus(); return
        }
        if (nav.inputContext.indexOf("assoc:") === 0) { var ext = nav.inputContext.substring(6); var f = settingsState.fileAssoc; f[ext] = v; settingsState.fileAssoc = f; saveSettings(); nav.view = "setup-assoc"; nav.sel = 0; nav.search = ""; launcherSearch.text = ""; refocus(); return }
        if (nav.inputContext === "go-install") { installGoPkg(v); return }
        var escaped = v.replace(/'/g, "'\\''")
        if (nav.inputContext === "tool") { var cmd = nav.inputTemplate.replace(/\{\}/g, escaped); runUtilityExec(cmd); return }
        if (!nav.projectName) return
        var safe = String(nav.projectName).replace(/[^a-zA-Z0-9_.-]/g, "-"); if (!safe) return
        var cmd2 = nav.inputTemplate.replace(/\{\}/g, escaped)
        var projDir = "\"$HOME/code/" + safe + "\""
        spawnInTerminal("cd " + projDir + " && " + cmd2 + "; rc=$?; if [ $rc -ne 0 ]; then echo; echo 'Command failed (exit '$rc')'; fi; echo; echo 'Press Enter to close'; read x")
        nav.launcherVisible = false
    }
    function scanScriptsForProject() {
        if (!nav.projectName) return
        var safe = String(nav.projectName).replace(/[^a-zA-Z0-9_.-]/g, "-"); if (!safe) return
        scriptsListModel.clear()
        scriptsScanProc.command = ["sh", "-c", "cd \"$HOME/code/" + safe + "\" && if [ -f package.json ]; then if command -v jq >/dev/null 2>&1; then jq -r '.scripts | to_entries[] | \"npm:\" + .key + \"|package.json|npm run \" + .key' package.json 2>/dev/null; else grep -A 100 '\"scripts\"' package.json | grep -oE '\"[a-zA-Z0-9:_-]+\":' | sed 's/[\":]//g' | head -20 | while read s; do echo \"npm:$s|package.json|npm run $s\"; done; fi; fi; if [ -f Cargo.toml ]; then echo 'cargo:build|Cargo.toml|cargo build'; echo 'cargo:test|Cargo.toml|cargo test'; echo 'cargo:run|Cargo.toml|cargo run'; echo 'cargo:clippy|Cargo.toml|cargo clippy'; fi; if [ -f go.mod ]; then echo 'go:build|go.mod|go build ./...'; echo 'go:test|go.mod|go test ./...'; echo 'go:run|go.mod|go run .'; fi; if [ -f Makefile ]; then grep -E '^[a-zA-Z_][a-zA-Z0-9_-]*:' Makefile | cut -d: -f1 | head -20 | while read t; do echo \"make:$t|Makefile|make $t\"; done; fi; if [ -d scripts ]; then find scripts -maxdepth 1 -type f -executable 2>/dev/null | head -10 | while read s; do echo \"$(basename $s)|scripts|./$s\"; done; fi"]
        scriptsScanProc.running = true; nav.view = "project-scripts"; nav.sel = 0
    }
    function projAction(cmd, errHint) {
        if (!nav.projectName) return
        var safe = String(nav.projectName).replace(/[^a-zA-Z0-9_.-]/g, "-")
        var projDir = "\"$HOME/code/" + safe + "\"", e = (errHint || "").replace(/'/g, "'\\''")
        var script = "cd " + projDir + " || { echo 'Project directory not found.'; read x; exit 1; }; " + cmd + "; rc=$?; if [ $rc -ne 0 ]; then echo; echo '--- ERROR (exit '$rc') ---'; echo '" + e + "'; fi; echo; echo 'Press Enter to close'; read x"
        spawnInTerminal(script); nav.launcherVisible = false
    }
    function gitAction(cmd, errHint) {
        if (!nav.projectName) return
        var safe = String(nav.projectName).replace(/[^a-zA-Z0-9_.-]/g, "-")
        var projDir = "\"$HOME/code/" + safe + "\"", e = (errHint || "Git command failed.").replace(/'/g, "'\\''")
        var script = "cd " + projDir + " || { echo 'Project directory not found.'; read x; exit 1; }; if ! git rev-parse --git-dir >/dev/null 2>&1; then echo 'Not a git repository.'; read x; exit 1; fi; " + cmd + "; rc=$?; if [ $rc -ne 0 ]; then echo; echo '--- ERROR (exit '$rc') ---'; echo '" + e + "'; echo; if ! git remote get-url origin >/dev/null 2>&1; then echo 'No remote \"origin\". Add one with:'; echo '  git remote add origin <url>'; fi; fi; echo; echo 'Press Enter to close'; read x"
        spawnInTerminal(script); nav.launcherVisible = false
    }
    function handleProjectAction(action) {
        if (!nav.projectName) return
        var safe = String(nav.projectName).replace(/[^a-zA-Z0-9_.-]/g, "-"); if (!safe) return
        var projDir = "\"$HOME/code/" + safe + "\"", wikiDir = "\"$HOME/.local/share/quickshell/wiki\"", wikiFile = wikiDir + "/" + safe + ".md"
        var ed = currentEditor()

        if (action === "scripts") scanScriptsForProject()
        else if (action === "terminal") spawnInTerminal("cd " + projDir + " && exec " + currentShell() + " -l")
        else if (action === "editor") spawnInTerminal("cd " + projDir + " && exec " + ed)
        else if (action === "custom-shell") spawnInTerminal("cd " + projDir + " && exec " + currentCustomShell() + " -l")
        else if (action === "bash") spawnInTerminal("cd " + projDir + " && exec /usr/local/bin/bash -l")
        else if (action === "zsh") spawnInTerminal("cd " + projDir + " && exec /usr/local/bin/zsh -l")
        else if (action === "vscode") spawnInTerminal("cd " + projDir + " && (command -v code >/dev/null 2>&1 && exec code .) || (command -v codium >/dev/null 2>&1 && exec codium .) || echo 'No VSCode installed'")
        else if (action === "tmux") spawnInTerminal("cd " + projDir + " && exec tmux new-session -A -s " + safe)
        else if (action === "file-manager") { Quickshell.execDetached(["sh", "-c", currentFileManager() + " \"$HOME/code/" + safe + "\" >/dev/null 2>&1 &"]); nav.launcherVisible = false }
        else if (action === "tail-log") projAction("f=$(ls -t logs/*.log *.log 2>/dev/null | head -1); if [ -n \"$f\" ]; then tail -f \"$f\"; else echo 'No .log file found.'; fi", "No logs found.")
        else if (action === "connect-db") projAction("if [ -f .env ]; then url=$(grep -E '^(DATABASE_URL|PG_URL|POSTGRES_URL|DB_URL)=' .env | head -1 | cut -d= -f2- | tr -d '\"' | tr -d \"'\"); if [ -n \"$url\" ]; then case \"$url\" in postgres*|postgresql*) exec psql \"$url\";; mysql*) exec mysql \"$url\";; mongodb*) exec mongosh \"$url\";; esac; fi; fi; sqlite=$(find . -maxdepth 2 -type f \\( -name '*.db' -o -name '*.sqlite' -o -name '*.sqlite3' \\) 2>/dev/null | head -1); if [ -n \"$sqlite\" ]; then exec sqlite3 \"$sqlite\"; fi; echo 'No DB config found.'", "No database configured.")
        else if (action === "install-deps") projAction("if [ -f Cargo.toml ]; then cargo fetch; elif [ -f package.json ]; then npm install; elif [ -f go.mod ]; then go mod download; elif [ -f requirements.txt ]; then pip install -r requirements.txt; else echo 'No dependency manager.'; fi", "Dependency install failed.")
        else if (action === "build") projAction("if [ -f Cargo.toml ]; then cargo build; elif [ -f package.json ]; then npm run build; elif [ -f go.mod ]; then go build ./...; elif [ -f Makefile ]; then make; else echo 'No build system.'; fi", "Build failed.")
        else if (action === "run") projAction("if [ -f Cargo.toml ]; then cargo run; elif [ -f package.json ]; then npm start; elif [ -f go.mod ]; then go run .; else echo 'No run command.'; fi", "Run failed.")
        else if (action === "test") projAction("if [ -f Cargo.toml ]; then cargo test; elif [ -f package.json ]; then npm test; elif [ -f go.mod ]; then go test ./...; else echo 'No test command.'; fi", "Tests failed.")
        else if (action === "test-watch") projAction("if command -v cargo-watch >/dev/null 2>&1 && [ -f Cargo.toml ]; then cargo watch -x test; elif command -v nodemon >/dev/null 2>&1 && [ -f package.json ]; then nodemon; else echo 'No watch tool found.'; fi", "Test watch failed.")
        else if (action === "lint") projAction("if [ -f Cargo.toml ]; then cargo clippy; elif [ -f package.json ]; then npx eslint . 2>/dev/null || echo 'no linter'; elif [ -f go.mod ]; then go vet ./...; else echo 'No linter.'; fi", "Lint failed.")
        else if (action === "format") projAction("if [ -f Cargo.toml ]; then cargo fmt; elif [ -f package.json ]; then npx prettier --write . 2>/dev/null || echo 'prettier not found'; elif [ -f go.mod ]; then gofmt -w .; else echo 'No formatter.'; fi", "Format failed.")
        else if (action === "coverage") projAction("if [ -f Cargo.toml ]; then cargo llvm-cov --html 2>/dev/null || cargo tarpaulin --out Html 2>/dev/null || echo 'coverage tool required'; elif [ -f package.json ]; then npx vitest run --coverage 2>/dev/null || npm test -- --coverage; elif [ -f go.mod ]; then go test -cover ./...; else echo 'No coverage tool.'; fi", "Coverage failed.")
        else if (action === "deps-outdated") projAction("if [ -f Cargo.toml ]; then cargo outdated 2>/dev/null || echo 'cargo-outdated not installed'; elif [ -f package.json ]; then npm outdated; elif [ -f requirements.txt ]; then pip list --outdated; else echo 'No dep manager.'; fi", "Outdated check failed.")
        else if (action === "git-status") gitAction("git status", "git status failed.")
        else if (action === "git-log") gitAction("git log --oneline -20", "No commits yet.")
        else if (action === "git-log-graph") gitAction("git log --oneline --graph --decorate --all -30", "No commits yet.")
        else if (action === "git-branches") gitAction("git branch -avv", "No branches.")
        else if (action === "git-pull") gitAction("git pull", "git pull failed.")
        else if (action === "git-push") gitAction("git push", "git push failed.")
        else if (action === "git-diff") gitAction("git diff", "No changes.")
        else if (action === "git-stash") gitAction("git stash", "Stash failed.")
        else if (action === "git-fetch") gitAction("git fetch --all --prune", "Fetch failed.")
        else if (action === "git-reset") gitAction("printf 'Hard reset to origin/main? [y/N] ' && read ans && if [ \"$ans\" = \"y\" ]; then git fetch origin && git reset --hard origin/main; fi", "Reset failed.")
        else if (action === "git-reflog") gitAction("git reflog -20", "Reflog failed.")
        else if (action === "git-undo") gitAction("git reset --soft HEAD~1 && git status", "Cannot undo.")
        else if (action === "git-discard") gitAction("printf 'Discard ALL uncommitted changes? [y/N] ' && read ans && if [ \"$ans\" = \"y\" ]; then git reset --hard && git clean -fd && echo 'Discarded.'; else echo 'Cancelled.'; fi", "Discard failed.")
        else if (action === "git-blame") promptInput("File to blame", "git blame {}")
        else if (action === "git-tag") promptInput("New tag name", "git tag {} && git push origin {}")
        else if (action === "checkout-branch") promptInput("Checkout branch", "git checkout {}")
        else if (action === "create-branch") promptInput("New branch name", "git checkout -b {}")
        else if (action === "commit") promptInput("Commit message", "git add -A && git commit -m '{}'")
        else if (action === "git-add-remote") promptInput("Remote URL", "git remote add origin {} && git remote -v")
        else if (action === "recent-branches") projAction("git for-each-ref --sort=-committerdate --format='%(refname:short) | %(committerdate:relative) | %(subject)' refs/heads/ | head -15", "Recent branches failed.")
        else if (action === "search-commits") promptInput("Search commit messages", "git log --oneline --grep='{}' -50")
        else if (action === "diff-main") projAction("git fetch origin 2>/dev/null; git diff origin/main...HEAD; echo; echo 'Press Enter to close'; read x", "Diff against main failed.")
        else if (action === "changelog") projAction("git log --pretty=format:'- %s (%h, %ad)' --date=short $(git describe --tags --abbrev=0 2>/dev/null)...HEAD 2>/dev/null | head -50 || git log --pretty=format:'- %s (%h, %ad)' --date=short | head -50; echo; echo 'Press Enter to close'; read x", "Changelog failed.")
        else if (action === "preview-md") projAction("if [ -f README.md ]; then glow README.md; else echo 'No README.md'; fi", "No markdown to preview.")
        else if (action === "readme") projAction("if [ -f README.md ]; then " + ed + " README.md; elif [ -f README ]; then " + ed + " README; else echo 'No README.'; fi", "No README.")
        else if (action === "env") projAction("if [ -f .env ]; then " + ed + " .env; elif [ -f .env.local ]; then " + ed + " .env.local; else echo 'No .env.'; fi", "No .env.")
        else if (action === "add-gitignore") projAction("if [ ! -f .gitignore ]; then printf 'node_modules/\\ntarget/\\n.env\\n.DS_Store\\n*.log\\n' > .gitignore && echo 'Created .gitignore'; " + ed + " .gitignore; else echo '.gitignore exists'; " + ed + " .gitignore; fi", "Add .gitignore failed.")
        else if (action === "add-license") projAction("if [ ! -f LICENSE ]; then printf 'MIT License\\n\\nCopyright (c) %s\\n' \"$(date +%Y) $(whoami)\" > LICENSE && echo 'Created LICENSE (MIT)'; " + ed + " LICENSE; else echo 'LICENSE exists'; " + ed + " LICENSE; fi", "Add LICENSE failed.")
        else if (action === "show-tree") projAction("if command -v tree >/dev/null 2>&1; then tree -L 3 -I 'node_modules|.git|target|venv|.venv|__pycache__'; else find . -maxdepth 3 -not -path '*/node_modules/*' -not -path '*/.git/*' -not -path '*/target/*' | head -80; fi", "Tree failed.")
        else if (action === "disk-usage") projAction("du -sh . && echo && du -sh * 2>/dev/null | sort -rh | head -20", "Disk usage failed.")
        else if (action === "loc") projAction("if command -v tokei >/dev/null 2>&1; then tokei; elif command -v cloc >/dev/null 2>&1; then cloc .; else find . -type f \\( -name '*.rs' -o -name '*.py' -o -name '*.js' -o -name '*.ts' -o -name '*.go' -o -name '*.c' -o -name '*.h' \\) -not -path '*/node_modules/*' -not -path '*/.git/*' -exec wc -l {} + 2>/dev/null | tail -1; fi", "LOC failed.")
        else if (action === "todos") projAction("grep -rn -E 'TODO|FIXME|XXX|HACK' . 2>/dev/null | grep -v '.git/' | head -50", "No TODOs.")
        else if (action === "search-files") promptInput("Search pattern in files", "grep -rn '{}' . 2>/dev/null | grep -v '.git/' | head -50")
        else if (action === "custom-cmd") promptInput("Command to run", "{}")
        else if (action === "copy-path") { Quickshell.execDetached(["sh", "-c", "printf '%s' \"$HOME/code/" + safe + "\" | wl-copy 2>/dev/null || true"]); nav.launcherVisible = false }
        else if (action === "duplicate") { Quickshell.execDetached(["sh", "-c", "mkdir -p \"$HOME/code\" && cp -r " + projDir + " \"$HOME/code/" + safe + "-copy-$(date +%s)\""]); nav.launcherVisible = false }
        else if (action === "archive") spawnInTerminal("mkdir -p ~/Downloads && cd \"$HOME/code\" && tar czf ~/Downloads/" + safe + "-$(date +%Y%m%d-%H%M%S).tar.gz " + safe + " && echo 'Archived.'; echo; echo 'Press Enter to close'; read x")
        else if (action === "wiki-add") { nav.view = "project-wiki-add"; if (wikiUrlInput) wikiUrlInput.text = ""; if (wikiContentInput) wikiContentInput.text = "" }
        else if (action === "wiki-open") spawnInTerminal("mkdir -p " + wikiDir + " && touch " + wikiFile + " && exec " + ed + " " + wikiFile)
        else if (action === "delete") spawnInTerminal("printf 'Delete project " + safe + "? [y/N] ' && read ans && if [ \"$ans\" = \"y\" ]; then rm -rf " + projDir + " && echo 'Deleted.'; else echo 'Cancelled.'; fi; echo; echo 'Press Enter to close'; read x")
        else if (action === "lazygit") spawnInTerminal("cd " + projDir + " && exec lazygit")
        else if (action === "tig") spawnInTerminal("cd " + projDir + " && exec tig")
        else if (action === "delta") spawnInTerminal("cd " + projDir + " && git diff | delta")
        else if (action === "fzf") spawnInTerminal("cd " + projDir + " && fzf --preview 'bat --style=numbers --color=always {}'")
        else if (action === "fzf-history") spawnInTerminal("cd " + projDir + "; history 2>/dev/null | fzf || echo 'no shell history'")
        else if (action === "zoxide") spawnInTerminal("cd " + projDir + " && exec zoxide query -i")
        else if (action === "direnv") spawnInTerminal("cd " + projDir + " && direnv allow && direnv status")
        else if (action === "pre-commit") projAction("pre-commit install && pre-commit run --all-files", "pre-commit failed.")
        else if (action === "shellcheck") projAction("find . -name '*.sh' -exec shellcheck {} +", "shellcheck found issues.")
        else if (action === "shfmt") projAction("find . -name '*.sh' -exec shfmt -w {} +", "shfmt failed.")
        else if (action === "hadolint") projAction("find . -name 'Dockerfile' -exec hadolint {} +", "hadolint failed.")
        else if (action === "trivy") projAction("trivy fs .", "trivy failed.")
        else if (action === "gitleaks") projAction("gitleaks detect --source . --no-banner", "gitleaks found issues.")
        else if (action === "trufflehog") projAction("trufflehog filesystem .", "trufflehog failed.")
        else if (action === "semgrep") projAction("semgrep --config auto .", "semgrep failed.")
        else if (action === "dust") projAction("dust -r .", "dust failed.")
        else if (action === "procs") projAction("procs", "procs failed.")
        else if (action === "sd") promptInput("Find and replace", "sd '{}' '' -p")
        else if (action === "yq") promptInput("YAML file to format", "yq eval '.' {}")
        else if (action === "xh") promptInput("URL to GET", "xh GET {}")
        else if (action === "mtr") promptInput("Host to trace", "mtr -rwzbc 10 {}")
        else if (action === "dog") promptInput("Domain to resolve", "dog {}")
        else if (action === "hyperfine") promptInput("Command to benchmark", "hyperfine '{}'")
        else if (action === "bandwhich") spawnInTerminal("bandwhich")
        else if (action === "go-build") projAction("go build ./...", "go build failed.")
        else if (action === "go-test") projAction("go test ./...", "go test failed.")
        else if (action === "go-tidy") projAction("go mod tidy && go mod download", "go mod tidy failed.")
        else if (action === "go-vet") projAction("go vet ./...", "go vet failed.")
        else if (action === "golangci") projAction("golangci-lint run", "golangci-lint failed.")
        else if (action === "gotestsum") projAction("gotestsum --format testname ./...", "gotestsum failed.")
        else if (action === "air") spawnInTerminal("cd " + projDir + " && exec air")
        else if (action === "cargo-watch") projAction("cargo watch -x run", "cargo watch failed.")
        else if (action === "cargo-tree") projAction("cargo tree", "cargo tree failed.")
        else if (action === "cargo-expand") projAction("cargo expand", "cargo expand failed.")
        else if (action === "cargo-udeps") projAction("cargo +nightly udeps", "cargo udeps failed.")
        else if (action === "cargo-machete") projAction("cargo machete", "cargo machete failed.")
        else if (action === "cargo-nextest") projAction("cargo nextest run", "nextest failed.")
        else if (action === "cargo-deny") projAction("cargo deny check", "cargo deny failed.")
        else if (action === "cargo-bloat") projAction("cargo bloat", "cargo bloat failed.")
        else if (action === "ruff") projAction("ruff check .", "ruff failed.")
        else if (action === "black") projAction("black .", "black failed.")
        else if (action === "mypy") projAction("mypy .", "mypy failed.")
        else if (action === "pyright") projAction("pyright", "pyright failed.")
        else if (action === "pytest") projAction("pytest -q", "pytest failed.")
        else if (action === "eslint") projAction("npx eslint . 2>/dev/null || eslint .", "eslint failed.")
        else if (action === "prettier") projAction("npx prettier --write . 2>/dev/null || prettier --write .", "prettier failed.")
        else if (action === "biome") projAction("npx @biomejs/biome check .", "biome failed.")
        else if (action === "vitest") projAction("npx vitest run", "vitest failed.")
        else if (action === "tokei") projAction("tokei", "tokei failed.")
        else if (action === "scc") projAction("scc", "scc failed.")
        else if (action === "lychee") projAction("if [ -f README.md ]; then lychee README.md; else echo 'No README.md'; fi", "lychee failed.")
        else if (action === "actionlint") projAction("if [ -d .github/workflows ]; then actionlint; else echo 'No .github/workflows'; fi", "actionlint failed.")
        else if (action === "pgcli") promptInput("Postgres URL", "pgcli '{}'")
        else if (action === "mycli") promptInput("MySQL URL", "mycli '{}'")
        else if (action === "litecli") promptInput("SQLite file", "litecli '{}'")
        else if (action === "tf-fmt") projAction("terraform fmt -recursive", "terraform fmt failed.")
        else if (action === "tf-validate") projAction("terraform validate", "terraform validate failed.")
        else if (action === "tf-plan") projAction("terraform plan", "terraform plan failed.")
        else if (action === "zellij") spawnInTerminal("cd " + projDir + " && exec zellij")
        else if (action === "btop") spawnInTerminal("exec btop")
        else if (action === "maven-build") projAction("if [ -f pom.xml ]; then mvn -q clean package; else echo 'No pom.xml'; fi", "maven failed.")
        else if (action === "gradle-build") projAction("if [ -f build.gradle ] || [ -f build.gradle.kts ]; then ./gradlew build 2>/dev/null || gradle build; else echo 'No gradle files'; fi", "gradle failed.")
        else if (action === "cmake-configure") projAction("if [ -f CMakeLists.txt ]; then mkdir -p build && cd build && cmake .. && cmake --build .; else echo 'No CMakeLists.txt'; fi", "cmake failed.")
        else if (action === "bazel-build") projAction("if [ -f WORKSPACE ] || [ -f MODULE.bazel ]; then bazel build //...; else echo 'Not a bazel workspace'; fi", "bazel failed.")
        else if (action === "compose-up") projAction("if [ -f docker-compose.yml ] || [ -f compose.yml ]; then docker compose up -d && docker compose ps; else echo 'No compose file'; fi", "compose up failed.")
        else if (action === "compose-down") projAction("if [ -f docker-compose.yml ] || [ -f compose.yml ]; then docker compose down; else echo 'No compose file'; fi", "compose down failed.")
        else if (action === "compose-logs") projAction("if [ -f docker-compose.yml ] || [ -f compose.yml ]; then docker compose logs --tail=100; else echo 'No compose file'; fi", "compose logs failed.")
        else if (action === "cert-check") promptInput("Hostname (no scheme)", "echo | openssl s_client -servername {} -connect {}:443 2>/dev/null | openssl x509 -noout -subject -issuer -dates")
    }
    function saveWikiNote() {
        if (!nav.projectName) return
        var safe = String(nav.projectName).replace(/[^a-zA-Z0-9_.-]/g, "-"); if (!safe) return
        var url = wikiUrlInput ? wikiUrlInput.text.trim() : "", content = wikiContentInput ? wikiContentInput.text.trim() : ""
        if (!url && !content) return
        var parts = []; if (url) parts.push("Link: " + url); if (content) parts.push(content)
        var note = parts.join("\n\n"), quoted = "'" + note.replace(/'/g, "'\\''") + "'"
        var wikiDir = "\"$HOME/.local/share/quickshell/wiki\"", wikiFile = wikiDir + "/" + safe + ".md"
        Quickshell.execDetached(["sh", "-c", "mkdir -p " + wikiDir + " && printf '\\n## %s\\n\\n%s\\n' \"$(date '+%Y-%m-%d %H:%M')\" " + quoted + " >> " + wikiFile])
        if (wikiUrlInput) wikiUrlInput.text = ""; if (wikiContentInput) wikiContentInput.text = ""
        nav.launcherVisible = false
    }
    function doPower(action) {
        if (!settingsState.pin) { nav.view = "pin-setup"; nav.pinValue = ""; Qt.callLater(function() { if (pinField) { pinField.text = ""; pinField.forceActiveFocus() } }); return }
        promptPinForPrivileged(action)
    }
    function doAction(action) {
        if (["lock","logout","suspend","reboot","poweroff"].indexOf(action) !== -1) { doPower(action); return }
        nav.launcherVisible = false
        if (action === "empty-trash") Quickshell.execDetached(["sh", "-c", "rm -rf ~/.local/share/Trash/* 2>/dev/null; echo 'Trash emptied'"])
        else if (action === "reload-sway") Quickshell.execDetached(["sh", "-c", "swaymsg reload"])
        else if (action === "screenshot") Quickshell.execDetached(["sh", "-c", "mkdir -p ~/Pictures && grim ~/Pictures/screenshot-$(date +%Y%m%d-%H%M%S).png"])
    }
    function doSystemAction(action) {
        nav.launcherVisible = false
        if (action === "service-status") spawnInTerminal("service -l 2>/dev/null || service -e 2>/dev/null || echo 'No service command'; echo; echo 'Press Enter to close'; read x")
        else if (action === "processes") spawnInTerminal("ps -ax -o pid,ppid,user,pcpu,pmem,comm | head -60; echo; echo 'Press Enter to close'; read x")
        else if (action === "top-cpu") spawnInTerminal("ps -ax -o pid,pcpu,comm | sort -k2 -rn | head -20; echo; echo 'Press Enter to close'; read x")
        else if (action === "top-mem") spawnInTerminal("ps -ax -o pid,pmem,comm | sort -k2 -rn | head -20; echo; echo 'Press Enter to close'; read x")
        else if (action === "dmesg") spawnInTerminal("dmesg 2>/dev/null | tail -80; echo; echo 'Press Enter to close'; read x")
        else if (action === "disk-usage-home") spawnInTerminal("df -h; echo; echo 'Press Enter to close'; read x")
        else if (action === "mounts") spawnInTerminal("mount; echo; echo 'Press Enter to close'; read x")
        else if (action === "ifaces") spawnInTerminal("ifconfig; echo; echo 'Press Enter to close'; read x")
        else if (action === "uptime") spawnInTerminal("uptime; echo; w -h 2>/dev/null; echo; echo 'Press Enter to close'; read x")
        else if (action === "sockets") spawnInTerminal("sockstat -4 -l 2>/dev/null || netstat -an | head -40; echo; echo 'Press Enter to close'; read x")
    }
    function doDevAction(action) {
        if (action === "hint-http") promptTool("URL to GET", "if command -v curlie >/dev/null 2>&1; then curlie GET {}; elif command -v http >/dev/null 2>&1; then http GET {}; else curl -s -i {}; fi")
        else if (action === "hint-b64") promptTool("Text to base64-encode", "printf '%s' {} | base64 -w0; echo")
        else if (action === "hint-ts") runUtilityCopy(String(Math.floor(Date.now() / 1000)))
        else if (action === "hint-pw") promptTool("Length (default 32)", "tr -dc 'A-Za-z0-9' </dev/urandom | head -c ${1:-32}; echo")
        else if (action === "hint-uuid") runUtilityCopy(genUuid())
        else if (action === "hint-grep") promptTool("Pattern in ~/code", "grep -rn '{}' ~/code 2>/dev/null | head -80")
        else if (action === "hint-diff") promptTool("Two files", "diff -u {} | head -100")
        else if (action === "hint-secrets") runUtilityExec("cd ~/code && grep -rn -E 'AKIA[0-9A-Z]{16}|-----BEGIN.*PRIVATE KEY|ghp_[a-zA-Z0-9]{36}|sk-[a-zA-Z0-9]{20,}' . 2>/dev/null | grep -v '.git/' | grep -v 'node_modules' | head -40")
        else if (action === "hint-license") runUtilityExec("for d in ~/code/*/; do if [ -f \"$d/LICENSE\" ]; then lic=$(head -1 \"$d/LICENSE\" | cut -c1-60); echo \"$(basename $d): $lic\"; fi; done | head -30")
        else if (action === "hint-dig") promptTool("Domain", "dig {} +short; echo; dig {}")
        else if (action === "hint-cert") promptTool("Domain", "echo | openssl s_client -servername {} -connect {}:443 2>/dev/null | openssl x509 -noout -subject -issuer -dates -ext subjectAltName")
        else if (action === "hint-scan") promptTool("Host", "nmap -sT {}")
        else if (action === "hint-port") promptTool("Port", "sockstat -4 -l 2>/dev/null | grep ':{} '; echo; lsof -i :{} 2>/dev/null | head -20")
    }
    function doInfraAction(action) {
        if (action === "service") spawnInTerminal("service -l 2>/dev/null || service -e; echo; echo 'Press Enter to close'; read x")
        else if (action === "zfs") spawnInTerminal("zfs list; echo; zfs list -t snapshot -o name,used,creation -s creation 2>/dev/null | tail -15; echo; echo 'Press Enter to close'; read x")
        else if (action === "jails") spawnInTerminal("jls 2>/dev/null || echo 'No jails'; echo; echo 'Press Enter to close'; read x")
        else if (action === "mount") spawnInTerminal("mount; echo; echo 'Press Enter to close'; read x")
        else if (action === "wifi") spawnInTerminal("ifconfig; echo; if command -v wpa_cli >/dev/null 2>&1; then wpa_cli scan_results 2>/dev/null | head -20; else ifconfig wlan0 scan 2>/dev/null | head -30; fi; echo; echo 'Press Enter to close'; read x")
        else if (action === "cve-scan") runPrivileged("pkg audit -F")
        else if (action === "big") spawnInTerminal("cd ~/code && du -sh */ 2>/dev/null | sort -rh | head -20; echo; echo 'Press Enter to close'; read x")
        else if (action === "clean") spawnInTerminal("echo '=== node_modules >90d ==='; find ~/code -maxdepth 3 -type d -name node_modules -mtime +90 2>/dev/null | head -10; echo; echo '=== target >30d ==='; find ~/code -maxdepth 3 -type d -name target -mtime +30 2>/dev/null | head -10; echo; echo 'Press Enter to close'; read x")
    }
    function doSshAction(action, host) { nav.launcherVisible = false; if (action === "connect") spawnInTerminal("exec ssh " + host); else if (action === "copy") Quickshell.execDetached(["sh", "-c", "printf 'ssh %s' '" + host + "' | wl-copy 2>/dev/null || true"]) }
    function doHistoryAction(kind, content) { nav.launcherVisible = false; if (kind === "shell") spawnInTerminal("cd ~; " + content + "; echo; echo 'Press Enter to close'; read x"); else if (kind === "clipboard") { var esc = content.replace(/'/g, "'\\''"); Quickshell.execDetached(["sh", "-c", "printf '%s' '" + esc + "' | wl-copy 2>/dev/null || true"]) } }
    function runUtilityCopy(value) { var esc = String(value).replace(/'/g, "'\\''"); Quickshell.execDetached(["sh", "-c", "printf '%s' '" + esc + "' | wl-copy 2>/dev/null || true"]); nav.launcherVisible = false }
    function runUtilityExec(cmd) { spawnInTerminal(String(cmd) + "; echo; echo 'Press Enter to close'; read x"); nav.launcherVisible = false }
    function lookupPort(port) { globalSearchModel.clear(); portOwnerProc.command = ["sh", "-c", "sockstat -4 -l 2>/dev/null | awk -v p=':" + port + "' '$5 == p {print $5\"|\"$3\"|\"$1\"|\"$1; exit}' | tr -d ':' || true; for pid in $(sockstat -4 2>/dev/null | awk -v p=':" + port + "' '$5 == p {print $3}'); do proc=$(ps -p $pid -o comm= 2>/dev/null); if [ -n \"$proc\" ]; then echo \"" + port + "|$pid|sockstat|$proc\"; break; fi; done"]; portOwnerProc.running = true }
    function lookupKill(name) { globalSearchModel.clear(); var safe = name.replace(/'/g, "'\\''"); killByNameProc.command = ["sh", "-c", "ps -ax -o pid=,rss=,comm= 2>/dev/null | grep -i '" + safe + "' | grep -v grep | head -10 | awk '{print $1\"|\"$2\"|\"$3}'"]; killByNameProc.running = true }
    function killPid(pid) { if (!pid) return; Quickshell.execDetached(["sh", "-c", "kill -TERM " + pid + " 2>/dev/null || kill -9 " + pid]); nav.launcherVisible = false }
    function executeWeb() { var q = nav.search.trim(); if (!q) return; var url = "https://duckduckgo.com/?q=" + encodeURIComponent(q); Quickshell.execDetached(["sh", "-c", "if command -v " + currentBrowser() + " >/dev/null 2>&1; then exec " + currentBrowser() + " '" + url + "'; else exec xdg-open '" + url + "'; fi"]); nav.launcherVisible = false }
    function executeTerminal() { var q = nav.search.trim(); if (!q) return; spawnInTerminal("cd ~; " + q + "; echo; echo 'Press Enter to close'; read x"); nav.launcherVisible = false }
    function executeUrl() { var q = nav.search.trim(); if (!q) return; if (!/^https?:\/\//.test(q)) q = "https://" + q; var url = q.replace(/'/g, "'\\''"); Quickshell.execDetached(["sh", "-c", "if command -v " + currentBrowser() + " >/dev/null 2>&1; then exec " + currentBrowser() + " '" + url + "'; else exec xdg-open '" + url + "'; fi"]); nav.launcherVisible = false }
    function executeCalc(result) { runUtilityCopy(result) }
    function openFileSmart(rawPath) {
        var clean = String(rawPath || "").trim(); if (!clean) return
        var ext = extOf(clean), assoc = assocFor(ext), quoted = shellQuote(clean)
        if (assoc) { spawnInTerminal("exec " + assoc + " " + quoted); nav.launcherVisible = false; return }
        if (["png","jpg","jpeg","gif","webp","bmp","svg","tiff","ico"].indexOf(ext) !== -1) { Quickshell.execDetached(["sh", "-c", "if command -v imv >/dev/null 2>&1; then exec imv " + quoted + "; else xdg-open " + quoted + " >/dev/null 2>&1 & fi"]); nav.launcherVisible = false; return }
        if (["mp4","mkv","webm","avi","mov","flv","mp3","flac","wav","ogg","m4a","opus"].indexOf(ext) !== -1) { Quickshell.execDetached(["sh", "-c", "if command -v mpv >/dev/null 2>&1; then exec mpv " + quoted + "; else xdg-open " + quoted + " >/dev/null 2>&1 & fi"]); nav.launcherVisible = false; return }
        if (ext === "pdf" || ext === "epub" || ext === "djvu") { Quickshell.execDetached(["sh", "-c", "if command -v zathura >/dev/null 2>&1; then exec zathura " + quoted + "; else xdg-open " + quoted + " >/dev/null 2>&1 & fi"]); nav.launcherVisible = false; return }
        spawnInTerminal("exec " + currentEditor() + " " + quoted); nav.launcherVisible = false
    }
    function navigateTo(view) {
        nav.view = view; nav.sel = 0; nav.search = ""; launcherSearch.text = ""
        if (view === "apps") filterApps()
        else if (view === "projects") { projectsListModel.clear(); projectsProc.running = true; rebuildProjectsList() }
        else if (view === "projects-myfiles") rebuildMyFiles()
        else if (view === "projects-devtools-git" || view === "projects-devtools-repos") { reposListModel.clear(); reposProc.running = true }
        else if (view === "projects-devtools-ssh") { sshListModel.clear(); sshProc.running = true }
        else if (view === "projects-devtools-tmux") { tmuxListModel.clear(); tmuxProc.running = true }
        else if (view === "projects-devtools-history") { historyListModel.clear(); shellHistoryProc.running = true; clipboardProc.running = true }
        else if (view === "setup-browser") { browserListModel.clear(); browsersProc.running = true }
        else if (view === "setup-terminal") { terminalListModel.clear(); terminalsProc.running = true }
        else if (view === "setup-editor") { editorListModel.clear(); editorsProc.running = true }
        else if (view === "setup-filemanager") { fileMgrListModel.clear(); fileManagersProc.running = true }
        else if (view === "setup-assoc") loadAssocModel()
        else if (view === "install-pkg") { pkgsSearchModel.clear(); filterSearchPkgs() }
        else if (view === "install-ports") {
            if (!nav.portsLoaded && !portsProc.running) {
                nav.portsLoading = true
                portsProc.running = true
            }
            filterPorts()
        }
        else if (view === "update-pkg") filterInstalledPkgs()
        else if (view === "style-font-sans" || view === "style-font-mono") filterFontFamilies()
        refocus()
    }
    function loadAssocModel() { fileAssocModel.clear(); var exts = ["txt","md","json","yaml","yml","toml","ini","conf","cfg","py","rs","js","ts","go","c","h","cpp","hpp","sh","xml","html","css","png","jpg","jpeg","gif","svg","mp4","mkv","mp3","flac","pdf","epub"]; for (var i = 0; i < exts.length; i++) fileAssocModel.append({ ext: exts[i], app: assocFor(exts[i]) }) }
    function currentModel() {
        if (nav.view === "main") return nav.search !== "" ? globalSearchModel : mainMenuModel
        if (nav.view === "apps") return filteredAppsModel
        if (nav.view === "style") return styleMenuModel
        if (nav.view === "style-themes") return filteredThemesModel
        if (nav.view === "style-backgrounds") return filteredBgsModel
        if (nav.view === "style-font-sans" || nav.view === "style-font-mono") return filteredFontFamiliesModel
        if (nav.view === "setup") return setupMenuModel
        if (nav.view === "setup-keybinds") return keybindsModel
        if (nav.view === "setup-browser") return browserListModel
        if (nav.view === "setup-terminal") return terminalListModel
        if (nav.view === "setup-editor") return editorListModel
        if (nav.view === "setup-filemanager") return fileMgrListModel
        if (nav.view === "setup-assoc") return fileAssocModel
        if (nav.view === "install") return installMenuModel
        if (nav.view === "install-pkg") return filteredPkgsSearchModel
        if (nav.view === "install-ports") return filteredPortsModel
        if (nav.view === "install-other") return otherMgrsModel
        if (nav.view === "install-mgr") return pkgMgrModel
        if (nav.view === "update") return updateMenuModel
        if (nav.view === "update-os") return updatOsMenuModel
        if (nav.view === "update-pkg-main") return updatPkgMenuModel
        if (nav.view === "update-pkg") return filteredPkgsInstalledModel
        if (nav.view === "projects") return projectsMenuModel
        if (nav.view === "projects-myfiles") return myFilesModel
        if (nav.view === "projects-devtools") return devToolsMenuModel
        if (nav.view === "projects-devtools-git") return reposListModel
        if (nav.view === "projects-devtools-gitactions") return gitMenuModel
        if (nav.view === "projects-devtools-devutilities") return devMenuModel
        if (nav.view === "projects-devtools-history") return historyListModel
        if (nav.view === "projects-devtools-repos") return reposListModel
        if (nav.view === "projects-devtools-ssh") return sshListModel
        if (nav.view === "projects-devtools-tmux") return tmuxListModel
        if (nav.view === "projects-devtools-infra") return infraMenuModel
        if (nav.view === "project-scripts") return scriptsListModel
        if (nav.view === "power") return powerMenuModel
        if (nav.view === "actions") return actionsMenuModel
        if (nav.view === "system") return systemMenuModel
        return mainMenuModel
    }
    function listCount() { return currentModel().count }
    function showSearch() { return ["main","apps","style-themes","style-backgrounds","style-font-sans","style-font-mono","install-pkg","install-ports","install-mgr","update-pkg","projects","projects-myfiles","projects-devtools","projects-devtools-git","projects-devtools-history","projects-devtools-repos","projects-devtools-ssh","projects-devtools-tmux"].indexOf(nav.view) !== -1 }
    function isFormView() { return ["install-git","install-download","about","help","project-new","project-detail","project-wiki-add","project-input","projects-settings","pin-setup","pin-verify"].indexOf(nav.view) !== -1 }
    function cardHeight() {
        if (nav.view === "about" || nav.view === "help" || nav.view === "project-detail" || nav.view === "projects-settings") return theme.maxCardHeight
        if (nav.view === "project-new") return 360
        if (nav.view === "project-wiki-add") return 480
        if (nav.view === "project-input") return 220
        if (nav.view === "pin-setup") return 300
        if (nav.view === "pin-verify") return 260
        if (nav.view === "install-git" || nav.view === "install-download") return 200
        var base = showSearch() ? 46 : 0, count = listCount(), rowH = (nav.view === "style-backgrounds") ? 48 : theme.rowHeight
        return Math.max(160, Math.min(theme.maxCardHeight, base + Math.max(1, count) * rowH + 2))
    }
    function labelOf(m) {
        if (!m) return ""
        if (nav.view === "main" && nav.search !== "") return s(m.title)
        if (nav.view === "projects-devtools-git" || nav.view === "projects-devtools-repos") return s(m.name)
        if (nav.view === "projects-devtools-tmux") return s(m.name) + "  ·  " + s(m.windows) + " win" + (m.attached ? " · attached" : "")
        if (nav.view === "projects-devtools-ssh") return s(m.host) + "  →  " + s(m.user) + "@" + s(m.hostname) + ":" + s(m.port)
        if (nav.view === "projects-devtools-history") return s(m.content)
        if (nav.view === "project-scripts") return s(m.name)
        if (nav.view === "setup-assoc") return "." + s(m.ext)
        if (nav.view === "projects-myfiles") return s(m.name)
        if (nav.view === "style-font-sans" || nav.view === "style-font-mono") return s(m.family)
        return s(m.label || m.name || m.key)
    }
    function subOf(m) {
        if (!m) return ""
        if (nav.view === "main" && nav.search !== "") {
            if (m.type === "calc") return "Copy result"
            if (m.type === "copy") return s(m.subtitle)
            if (m.type === "url") return s(m.subtitle) || "Open in browser"
            if (m.type === "file") return "Open with association"
            if (m.type === "exec") return "Run: " + s(m.subtitle)
            if (m.type === "exec-smart") return s(m.subtitle)
            if (m.type === "explain-smart") return s(m.subtitle)
            if (m.type === "port") return s(m.subtitle)
            if (m.type === "kill") return s(m.subtitle)
            if (m.type === "port-owner") return "Enter to send SIGTERM"
            if (m.type === "kill-proc") return "Enter to kill (SIGTERM)"
            if (m.type === "web") return "Search the web"
            if (m.type === "terminal") return "Run in terminal"
            if (m.type === "nav") return "Navigate"
            if (m.type === "power") return "Power action (PIN required)"
            if (m.type === "action") return "Quick action"
            if (m.type === "sysaction") return "System tool"
            return "[" + s(m.type).toUpperCase() + "]"
        }
        if (nav.view === "setup-assoc") return m.app ? "Current: " + m.app : "Not set — Enter to set"
        if (nav.view === "projects") return s(m.desc) || "Open"
        if (nav.view === "projects-devtools") return s(m.desc)
        if (nav.view === "projects-devtools-git" || nav.view === "projects-devtools-repos") { var d = parseInt(s(m.dirty)) || 0; return s(m.branch) + "   " + (d > 0 ? "●" + d + " modified" : "✓ clean") + "   " + s(m.lastCommit) + " " + s(m.lastAge) }
        if (nav.view === "projects-devtools-gitactions") return "Run against " + s(nav.projectName)
        if (nav.view === "projects-devtools-tmux") return s(m.path)
        if (nav.view === "projects-devtools-ssh") return s(m.hostname)
        if (nav.view === "projects-devtools-history") return s(m.kind)
        if (nav.view === "project-scripts") return s(m.source) + " → " + s(m.command)
        if (nav.view === "install-pkg") { if (isInstalled(m.name)) return "Installed " + installedVersion(m.name); return s(m.version) || "" }
        if (nav.view === "update-pkg") return "Installed " + s(m.version)
        if (nav.view === "install-ports") return s(m.path)
        if (nav.view === "setup-keybinds") return s(m.action)
        if (nav.view === "install-other") return s(m.note)
        if (nav.view === "install-mgr") { var p = []; if (s(m.version).length > 0) p.push(s(m.version)); if (s(m.note).length > 0) p.push(s(m.note)); return p.join("  ·  ") }
        if (nav.view === "setup-browser" || nav.view === "setup-terminal" || nav.view === "setup-editor" || nav.view === "setup-filemanager") return s(m.exec)
        if (nav.view === "style-font-sans" || nav.view === "style-font-mono") return s(m.family)
        return ""
    }
    function refocus() { Qt.callLater(function() { if (!nav.launcherVisible) return; if (showSearch() && launcherSearch) launcherSearch.forceActiveFocus(); else if (!isFormView() && theList) theList.forceActiveFocus() }) }
    function goBack() {
        if (nav.view === "main") { nav.launcherVisible = false; return }
        if (nav.view === "project-input") { if (nav.inputContext.indexOf("setting:") === 0) nav.view = "projects-settings"; else if (nav.inputContext.indexOf("assoc:") === 0) nav.view = "setup-assoc"; else if (nav.inputContext === "go-install") nav.view = "install-other"; else nav.view = "project-detail" }
        else if (nav.view === "project-scripts") nav.view = "project-detail"
        else if (nav.view === "project-detail" || nav.view === "project-wiki-add" || nav.view === "project-new") nav.view = "projects"
        else if (nav.view === "projects-settings") nav.view = "projects"
        else if (nav.view === "projects-myfiles") nav.view = "projects"
        else if (nav.view === "projects-devtools-gitactions") nav.view = "projects-devtools-git"
        else if (nav.view.indexOf("projects-devtools-") === 0) nav.view = "projects-devtools"
        else if (nav.view === "projects-devtools") nav.view = "projects"
        else if (nav.view === "help") nav.view = "about"
        else if (nav.view.indexOf("style-") === 0) nav.view = "style"
        else if (nav.view.indexOf("setup-") === 0) nav.view = "setup"
        else if (nav.view.indexOf("install-") === 0) nav.view = "install"
        else if (nav.view === "update-os" || nav.view === "update-pkg-main" || nav.view === "update-pkg") nav.view = "update"
        else if (nav.view === "pin-verify") { nav.pendingPrivileged = ""; nav.pinValue = ""; if (pinVerifyField) pinVerifyField.text = ""; nav.view = "main" }
        else if (nav.view === "pin-setup") { /* blocked */ }
        else nav.view = "main"
        nav.sel = 0; nav.search = ""; launcherSearch.text = ""; refocus()
    }
    function handleEnter() { activateItem(nav.sel) }
    function activateItem(idx) {
        var m = currentModel().get(idx); if (!m) return
        if (m.type === "copy") { runUtilityCopy(m.value); return }
        if (m.type === "exec") { runUtilityExec(s(m.cmd)); return }
        if (m.type === "exec-smart") { spawnInTerminal("cd ~; " + String(m.command || "") + "; echo; echo 'Press Enter to close'; read x"); nav.launcherVisible = false; return }
        if (m.type === "explain-smart") { var url1 = "https://explainshell.com/explain?cmd=" + encodeURIComponent(m.command); Quickshell.execDetached(["sh", "-c", "if command -v " + currentBrowser() + " >/dev/null 2>&1; then exec " + currentBrowser() + " '" + url1 + "'; else exec xdg-open '" + url1 + "'; fi"]); nav.launcherVisible = false; return }
        if (m.type === "url") { if (m.url) { Quickshell.execDetached(["sh", "-c", "if command -v " + currentBrowser() + " >/dev/null 2>&1; then exec " + currentBrowser() + " '" + m.url + "'; else exec xdg-open '" + m.url + "'; fi"]); nav.launcherVisible = false } else executeUrl(); return }
        if (m.type === "port") { lookupPort(m.port); return }
        if (m.type === "kill") { lookupKill(m.name); return }
        if (m.type === "port-owner" || m.type === "kill-proc") { killPid(m.pid); return }
        if (m.type === "web") { executeWeb(); return }
        if (m.type === "terminal") { executeTerminal(); return }
        if (m.type === "calc") { executeCalc(m.result); return }
        if (m.type === "file") { openFileSmart(s(m.title)); return }
        if (m.type === "nav") { if (s(m.view).indexOf("update::") === 0) { var act = s(m.view).substring(8); if (act === "os-update") navigateTo("update-os"); else if (act === "pkg-update") navigateTo("update-pkg-main") } else navigateTo(s(m.view)); return }
        if (m.type === "power") { doPower(s(m.action)); return }
        if (m.type === "action") { doAction(s(m.action)); return }
        if (m.type === "sysaction") { doSystemAction(s(m.action)); return }

        if (nav.view === "main") {
            if (nav.search !== "") { if (m.type === "app") launchApp(m.exec, m.terminal); else if (m.type === "theme") applyTheme(m); else if (m.type === "project") openProjectDetail(m.title); return }
            var a = m.action
            if (a === "apps") navigateTo("apps"); else if (a === "style") navigateTo("style"); else if (a === "setup") navigateTo("setup"); else if (a === "install") navigateTo("install"); else if (a === "update") navigateTo("update"); else if (a === "projects") navigateTo("projects"); else if (a === "power") navigateTo("power"); else if (a === "actions") navigateTo("actions"); else if (a === "system") navigateTo("system"); else if (a === "about") navigateTo("about")
        }
        else if (nav.view === "apps") launchApp(m.exec, m.terminal)
        else if (nav.view === "style-themes") applyTheme(m)
        else if (nav.view === "style-backgrounds") setWallpaper(m.url)
        else if (nav.view === "style-font-sans") { theme.fontSans = m.family; saveSettings(); goBack() }
        else if (nav.view === "style-font-mono") { theme.fontMono = m.family; saveSettings(); goBack() }
        else if (nav.view === "style") navigateTo(s(m.view))
        else if (nav.view === "setup") navigateTo(s(m.view))
        else if (nav.view === "setup-browser") { settingsState.browser = m.exec; saveSettings(); goBack() }
        else if (nav.view === "setup-terminal") { settingsState.terminal = m.exec; saveSettings(); goBack() }
        else if (nav.view === "setup-editor") { settingsState.editor = m.exec; saveSettings(); goBack() }
        else if (nav.view === "setup-filemanager") { settingsState.fileManager = m.exec; saveSettings(); goBack() }
        else if (nav.view === "setup-customshell") promptSetting("customShell")
        else if (nav.view === "setup-assoc") promptAssoc(m.ext)
        else if (nav.view === "install") { if (m.view === "install-git" || m.view === "install-download") { nav.view = m.view; nav.sel = 0; nav.search = ""; launcherSearch.text = ""; refocus() } else navigateTo(s(m.view)) }
        else if (nav.view === "install-pkg") { if (isInstalled(m.name)) upgradePkg(m.name); else installPkg(m.name) }
        else if (nav.view === "install-ports") buildPort(m.path)
        else if (nav.view === "install-other") {
            pkgMgr.name = m.name; pkgMgr.installCmd = m.command
            pkgMgrModel.clear()
            nav.view = "install-mgr"; nav.sel = 0; nav.search = ""; launcherSearch.text = ""; refocus()
        }
        else if (nav.view === "install-mgr") installMgrPkg(m.name)
        else if (nav.view === "update") { if (m.action === "os-update") navigateTo("update-os"); else if (m.action === "pkg-update") navigateTo("update-pkg-main") }
        else if (nav.view === "update-os") { if (m.action === "os-upgrade-version") runPrivileged("freebsd-update fetch install"); else if (m.action === "os-update-all") runPrivileged("freebsd-update fetch install && pkg update && pkg upgrade -y") }
        else if (nav.view === "update-pkg-main") { if (m.action === "pkg-refresh") runPrivileged("pkg update"); else if (m.action === "pkg-upgrade-all") runPrivileged("pkg upgrade -y"); else if (m.action === "pkg-upgrade-one") navigateTo("update-pkg") }
        else if (nav.view === "update-pkg") updateSpecificPkg(m.name)
        else if (nav.view === "projects") { if (m.action === "devtools") navigateTo("projects-devtools"); else if (m.action === "myfiles") navigateTo("projects-myfiles"); else if (m.action === "new") { nav.view = "project-new"; nav.projectName = ""; nav.projectLang = "Generic"; nav.sel = 0; nav.search = ""; launcherSearch.text = "" } else openProjectDetail(m.name) }
        else if (nav.view === "projects-myfiles") { if (m.action === "new") { nav.view = "project-new"; nav.projectName = ""; nav.projectLang = "Generic"; nav.sel = 0; nav.search = ""; launcherSearch.text = "" } else if (m.action === "open-folder") openCodeFolder(); else openProjectDetail(m.name) }
        else if (nav.view === "projects-devtools") {
            if (m.action === "git") navigateTo("projects-devtools-git")
            else if (m.action === "git-clone") { nav.view = "install-git"; nav.sel = 0; nav.search = ""; launcherSearch.text = ""; refocus() }
            else if (m.action === "git-add") promptTool("Path to existing directory", "mkdir -p ~/code && t='{}'; if [ -d \"$t\" ]; then ln -sfn \"$t\" ~/code/$(basename \"$t\"); echo \"Linked $t\"; else echo \"Not found: $t\"; fi")
            else if (m.action === "devutilities") navigateTo("projects-devtools-devutilities")
            else if (m.action === "history") navigateTo("projects-devtools-history")
            else if (m.action === "repos") navigateTo("projects-devtools-repos")
            else if (m.action === "ssh") navigateTo("projects-devtools-ssh")
            else if (m.action === "tmux") navigateTo("projects-devtools-tmux")
            else if (m.action === "infra") navigateTo("projects-devtools-infra")
            else if (m.action === "rg") promptTool("ripgrep pattern in ~/code", "rg '{}' ~/code")
            else if (m.action === "fd") promptTool("fd find in ~/code", "fd '{}' ~/code")
            else if (m.action === "bat") promptTool("File to bat", "bat {}")
            else if (m.action === "jq") promptTool("JSON file", "jq . {}")
            else if (m.action === "ncdu") spawnInTerminal("ncdu ~/code; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "htop") spawnInTerminal("htop; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "pkg-audit") runPrivileged("pkg audit -F")
            else if (m.action === "freebsd-update") runPrivileged("freebsd-update fetch install")
            else if (m.action === "sysrc") promptTool("sysrc variable", "sysrc {}")
            else if (m.action === "containers") spawnInTerminal("docker ps 2>/dev/null || podman ps 2>/dev/null || echo 'No container runtime.'; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "nix") spawnInTerminal("nix-shell -p nix-info --run 'nix-info -m' 2>/dev/null || echo 'Nix not installed.'; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "lazygit") spawnInTerminal("cd ~/code && exec lazygit")
            else if (m.action === "tig") spawnInTerminal("cd ~/code && exec tig")
            else if (m.action === "delta") spawnInTerminal("cd ~/code && git diff | delta")
            else if (m.action === "fzf") spawnInTerminal("cd ~/code && fzf --preview 'bat --style=numbers --color=always {}'")
            else if (m.action === "zoxide") spawnInTerminal("cd ~/code && exec zoxide query -i")
            else if (m.action === "direnv") spawnInTerminal("cd ~/code && direnv allow && direnv status")
            else if (m.action === "pre-commit") spawnInTerminal("cd ~/code && pre-commit run --all-files")
            else if (m.action === "shellcheck") spawnInTerminal("cd ~/code && find . -name '*.sh' -exec shellcheck {} +")
            else if (m.action === "shfmt") spawnInTerminal("cd ~/code && find . -name '*.sh' -exec shfmt -w {} +")
            else if (m.action === "hadolint") spawnInTerminal("cd ~/code && find . -name 'Dockerfile' -exec hadolint {} +")
            else if (m.action === "trivy") spawnInTerminal("cd ~/code && trivy fs .")
            else if (m.action === "dust") spawnInTerminal("cd ~/code && dust -r .")
            else if (m.action === "procs") spawnInTerminal("procs")
            else if (m.action === "sd") promptTool("Find and replace", "sd '{}' '' -p")
            else if (m.action === "yq") promptTool("YAML file", "yq eval '.' {}")
            else if (m.action === "xh") promptTool("URL", "xh GET {}")
            else if (m.action === "mtr") promptTool("Host", "mtr -rwzbc 10 {}")
            else if (m.action === "dog") promptTool("Domain", "dog {}")
            else if (m.action === "hyperfine") promptTool("Command", "hyperfine '{}'")
            else if (m.action === "bandwhich") spawnInTerminal("bandwhich")
            else if (m.action === "go-build") spawnInTerminal("cd ~/code && go build ./...; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "go-test") spawnInTerminal("cd ~/code && go test ./...; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "go-tidy") spawnInTerminal("cd ~/code && go mod tidy; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "go-vet") spawnInTerminal("cd ~/code && go vet ./...; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "golangci") spawnInTerminal("cd ~/code && golangci-lint run; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "gotestsum") spawnInTerminal("cd ~/code && gotestsum --format testname ./...; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "air") spawnInTerminal("cd ~/code && exec air")
            else if (m.action === "cargo-watch") spawnInTerminal("cd ~/code && cargo watch -x run; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "cargo-tree") spawnInTerminal("cd ~/code && cargo tree; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "cargo-expand") spawnInTerminal("cd ~/code && cargo expand; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "cargo-udeps") spawnInTerminal("cd ~/code && cargo +nightly udeps; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "cargo-machete") spawnInTerminal("cd ~/code && cargo machete; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "cargo-nextest") spawnInTerminal("cd ~/code && cargo nextest run; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "cargo-deny") spawnInTerminal("cd ~/code && cargo deny check; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "cargo-bloat") spawnInTerminal("cd ~/code && cargo bloat; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "ruff") spawnInTerminal("cd ~/code && ruff check .; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "black") spawnInTerminal("cd ~/code && black .; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "mypy") spawnInTerminal("cd ~/code && mypy .; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "pyright") spawnInTerminal("cd ~/code && pyright; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "pytest") spawnInTerminal("cd ~/code && pytest -q; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "eslint") spawnInTerminal("cd ~/code && (npx eslint . 2>/dev/null || eslint .); echo; echo 'Press Enter to close'; read x")
            else if (m.action === "prettier") spawnInTerminal("cd ~/code && (npx prettier --write . 2>/dev/null || prettier --write .); echo; echo 'Press Enter to close'; read x")
            else if (m.action === "biome") spawnInTerminal("cd ~/code && npx @biomejs/biome check .; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "vitest") spawnInTerminal("cd ~/code && npx vitest run; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "tokei") spawnInTerminal("cd ~/code && tokei; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "scc") spawnInTerminal("cd ~/code && scc; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "lychee") spawnInTerminal("cd ~/code && [ -f README.md ] && lychee README.md || echo 'No README.md'; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "actionlint") spawnInTerminal("cd ~/code && [ -d .github/workflows ] && actionlint || echo 'No .github/workflows'; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "pgcli") promptTool("Postgres URL", "pgcli '{}'")
            else if (m.action === "mycli") promptTool("MySQL URL", "mycli '{}'")
            else if (m.action === "litecli") promptTool("SQLite file", "litecli '{}'")
            else if (m.action === "tf-fmt") spawnInTerminal("cd ~/code && terraform fmt -recursive; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "tf-validate") spawnInTerminal("cd ~/code && terraform validate; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "tf-plan") spawnInTerminal("cd ~/code && terraform plan; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "zellij") spawnInTerminal("cd ~/code && exec zellij")
            else if (m.action === "btop") spawnInTerminal("exec btop")
            else if (m.action === "glances") spawnInTerminal("glances")
            else if (m.action === "iftop") spawnInTerminal("doas iftop -n")
            else if (m.action === "nethogs") spawnInTerminal("doas nethogs")
            else if (m.action === "ss") spawnInTerminal("sockstat -4 -l; echo; netstat -an | head -40; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "traceroute") promptTool("Host to trace", "traceroute {}")
            else if (m.action === "websocat") promptTool("WebSocket URL", "websocat {}")
            else if (m.action === "gitleaks") spawnInTerminal("cd ~/code && gitleaks detect --source . --no-banner; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "trufflehog") spawnInTerminal("cd ~/code && trufflehog filesystem .; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "semgrep") spawnInTerminal("cd ~/code && semgrep --config auto .; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "kubectl") spawnInTerminal("kubectl get all -A; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "k9s") spawnInTerminal("exec k9s")
            else if (m.action === "openssl") spawnInTerminal("openssl version -a; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "gpg-list") spawnInTerminal("gpg --list-keys; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "xxd") promptTool("File to hex-dump", "xxd {} | head -40; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "hexdump") promptTool("File to hex-dump", "hexdump -C {} | head -40; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "sha256") promptTool("File to hash", "(sha256 -r {} 2>/dev/null || sha256sum {}) | head -5; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "md5") promptTool("File to hash", "(md5 -r {} 2>/dev/null || md5sum {}) | head -5; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "curl") promptTool("URL to download", "curl -LO {}; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "wget") promptTool("URL to download", "wget {}; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "strace") promptTool("Command to trace", "strace -f {}")
            else if (m.action === "lsof") spawnInTerminal("lsof | head -40; echo; echo 'Press Enter to close'; read x")
            else if (m.action === "watch") promptTool("Command to watch", "watch -n 2 '{}'")
            else if (m.action === "glow") promptTool("Markdown file", "glow {}")
            else if (m.action === "xsv") promptTool("CSV file", "xsv stats {}")
        }
        else if (nav.view === "projects-devtools-git") enterGitActions(m.name)
        else if (nav.view === "projects-devtools-gitactions") handleProjectAction(m.action)
        else if (nav.view === "projects-devtools-devutilities") doDevAction(s(m.action))
        else if (nav.view === "projects-devtools-history") { if (m.kind === "shell") doHistoryAction("shell", m.content); else if (m.kind === "clipboard") doHistoryAction("clipboard", m.content) }
        else if (nav.view === "projects-devtools-repos") openProjectDetail(m.name)
        else if (nav.view === "projects-devtools-ssh") doSshAction("connect", m.host)
        else if (nav.view === "projects-devtools-tmux") { if (m.name) spawnInTerminal("exec tmux attach -t " + m.name) }
        else if (nav.view === "projects-devtools-infra") doInfraAction(m.action)
        else if (nav.view === "project-scripts") { if (m.command && m.command.length > 0 && m.source) handleProjectScriptRun(m.command) }
        else if (nav.view === "power") doPower(m.action)
        else if (nav.view === "actions") doAction(m.action)
        else if (nav.view === "system") doSystemAction(m.action)
    }
    function handleProjectScriptRun(cmd) { if (!nav.projectName || !cmd) return; var safe = String(nav.projectName).replace(/[^a-zA-Z0-9_.-]/g, "-"); var projDir = "\"$HOME/code/" + safe + "\""; spawnInTerminal("cd " + projDir + " && " + cmd + "; rc=$?; if [ $rc -ne 0 ]; then echo; echo 'Script failed (exit '$rc')'; fi; echo; echo 'Press Enter to close'; read x"); nav.launcherVisible = false }
    function submitPinSetup() {
        var v = nav.pinValue.trim(); if (v.length < 6) return
        settingsState.pin = v; saveSettings(); nav.pinValue = ""; nav.view = "main"; nav.sel = 0
        if (pinField) pinField.text = ""
        refocus()
    }
    function submitPinVerify() {
        var v = nav.pinValue.trim()
        if (v === settingsState.pin) {
            var action = nav.pendingPrivileged; nav.pendingPrivileged = ""; nav.pinValue = ""; nav.view = "main"
            if (pinVerifyField) pinVerifyField.text = ""
            executePrivilegedAction(action)
        } else {
            nav.pinValue = ""
            if (pinVerifyField) { pinVerifyField.text = ""; pinVerifyField.forceActiveFocus() }
        }
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void {
            nav.launcherVisible = !nav.launcherVisible
            if (nav.launcherVisible) { nav.view = "main"; nav.search = ""; nav.sel = 0; launcherSearch.text = ""; Qt.callLater(function() { if (launcherSearch) launcherSearch.forceActiveFocus() }) }
        }
    }

    Component.onCompleted: {
        settingsLoadProc.running = true
        appsProc.running = true
        pkgsInstalledProc.running = true
        projectsProc.running = true
        filterThemes(); filterBgs(); loadAssocModel(); filterFontFamilies()
    }

    property var projectActions: [
        { type: "header", label: "RUN" },
        { icon: "\uf04b", label: "Run script…", action: "scripts" },
        { icon: "\uf120", label: "Open in Terminal", action: "terminal" },
        { icon: "\uf044", label: "Open in Editor", action: "editor" },
        { icon: "\uf121", label: "Open in VSCode", action: "vscode" },
        { icon: "\uf120", label: "Open in custom shell", action: "custom-shell" },
        { icon: "\uf120", label: "Open in bash", action: "bash" },
        { icon: "\uf120", label: "Open in zsh", action: "zsh" },
        { icon: "\uf489", label: "Open in tmux", action: "tmux" },
        { icon: "\uf07b", label: "File Manager", action: "file-manager" },
        { icon: "\uf0c5", label: "Copy Path", action: "copy-path" },
        { type: "header", label: "DEVELOP" },
        { icon: "\uf019", label: "Install Dependencies", action: "install-deps" },
        { icon: "\uf085", label: "Build", action: "build" },
        { icon: "\uf144", label: "Run", action: "run" },
        { icon: "\uf0c3", label: "Test", action: "test" },
        { icon: "\uf0e7", label: "Test (watch)", action: "test-watch" },
        { icon: "\uf06e", label: "Lint", action: "lint" },
        { icon: "\uf0d0", label: "Format", action: "format" },
        { icon: "\uf0c3", label: "Coverage report", action: "coverage" },
        { icon: "\uf0db", label: "Deps: Outdated", action: "deps-outdated" },
        { icon: "\uf0ad", label: "Show Tree", action: "show-tree" },
        { icon: "\uf1c6", label: "Disk Usage", action: "disk-usage" },
        { icon: "\uf036", label: "Lines of Code", action: "loc" },
        { icon: "\uf05a", label: "Find TODOs", action: "todos" },
        { icon: "\uf002", label: "Search in Files", action: "search-files" },
        { icon: "\uf0ad", label: "Custom Command", action: "custom-cmd" },
        { type: "header", label: "BUILD" },
        { icon: "\uf085", label: "Maven build", action: "maven-build" },
        { icon: "\uf085", label: "Gradle build", action: "gradle-build" },
        { icon: "\uf085", label: "CMake configure", action: "cmake-configure" },
        { icon: "\uf085", label: "Bazel build", action: "bazel-build" },
        { type: "header", label: "GIT" },
        { icon: "\uf1d3", label: "Status", action: "git-status" },
        { icon: "\uf1da", label: "Log", action: "git-log" },
        { icon: "\uf1da", label: "Log (graph)", action: "git-log-graph" },
        { icon: "\uf0db", label: "Branches", action: "git-branches" },
        { icon: "\uf078", label: "Pull", action: "git-pull" },
        { icon: "\uf093", label: "Push", action: "git-push" },
        { icon: "\uf0e2", label: "Fetch", action: "git-fetch" },
        { icon: "\uf0e2", label: "Diff", action: "git-diff" },
        { icon: "\uf187", label: "Stash", action: "git-stash" },
        { icon: "\uf0e2", label: "Reflog", action: "git-reflog" },
        { icon: "\uf0e2", label: "Reset to origin/main", action: "git-reset" },
        { icon: "\uf0e2", label: "Undo Last Commit", action: "git-undo" },
        { icon: "\uf12d", label: "Discard All Changes", action: "git-discard" },
        { icon: "\uf007", label: "Blame File", action: "git-blame" },
        { icon: "\uf02b", label: "Create Tag", action: "git-tag" },
        { icon: "\uf067", label: "Checkout Branch", action: "checkout-branch" },
        { icon: "\uf0d8", label: "Create Branch", action: "create-branch" },
        { icon: "\uf044", label: "Commit", action: "commit" },
        { icon: "\uf0c1", label: "Add Remote", action: "git-add-remote" },
        { icon: "\uf0db", label: "Recent branches", action: "recent-branches" },
        { icon: "\uf002", label: "Search commits", action: "search-commits" },
        { icon: "\uf0e2", label: "Diff against main", action: "diff-main" },
        { type: "header", label: "PROJECT" },
        { icon: "\uf02d", label: "Open README", action: "readme" },
        { icon: "\uf02d", label: "Preview Markdown", action: "preview-md" },
        { icon: "\uf02d", label: "Generate CHANGELOG", action: "changelog" },
        { icon: "\uf013", label: "View .env", action: "env" },
        { icon: "\uf02d", label: "Tail Latest Log", action: "tail-log" },
        { icon: "\uf1c0", label: "Connect to Database", action: "connect-db" },
        { icon: "\uf02d", label: "Add .gitignore", action: "add-gitignore" },
        { icon: "\uf02d", label: "Add LICENSE (MIT)", action: "add-license" },
        { icon: "\uf24d", label: "Duplicate Project", action: "duplicate" },
        { icon: "\uf1c6", label: "Archive Project", action: "archive" },
        { icon: "\uf0c1", label: "Add Wiki Note", action: "wiki-add" },
        { icon: "\uf02d", label: "Open Wiki File", action: "wiki-open" },
        { icon: "\uf1f8", label: "Delete Project", action: "delete" },
        { type: "header", label: "SECURITY" },
        { icon: "\uf1c0", label: "Security scan (trivy)", action: "trivy" },
        { icon: "\uf132", label: "Secrets scan (gitleaks)", action: "gitleaks" },
        { icon: "\uf132", label: "Secrets (trufflehog)", action: "trufflehog" },
        { icon: "\uf06e", label: "Static analysis (semgrep)", action: "semgrep" },
        { icon: "\uf023", label: "SSL cert for host", action: "cert-check" },
        { type: "header", label: "CONTAINERS" },
        { icon: "\uf0c0", label: "Compose up", action: "compose-up" },
        { icon: "\uf0c0", label: "Compose down", action: "compose-down" },
        { icon: "\uf0c0", label: "Compose logs", action: "compose-logs" },
        { type: "header", label: "TOOLS" },
        { icon: "\uf1d3", label: "lazygit", action: "lazygit" },
        { icon: "\uf1da", label: "tig", action: "tig" },
        { icon: "\uf0e2", label: "delta diff", action: "delta" },
        { icon: "\uf002", label: "fzf (find file)", action: "fzf" },
        { icon: "\uf002", label: "fzf (history)", action: "fzf-history" },
        { icon: "\uf07b", label: "zoxide", action: "zoxide" },
        { icon: "\uf013", label: "direnv", action: "direnv" },
        { icon: "\uf0c3", label: "pre-commit", action: "pre-commit" },
        { icon: "\uf06e", label: "shellcheck", action: "shellcheck" },
        { icon: "\uf0d0", label: "shfmt", action: "shfmt" },
        { icon: "\uf0c0", label: "hadolint", action: "hadolint" },
        { icon: "\uf1c6", label: "dust", action: "dust" },
        { icon: "\uf085", label: "procs", action: "procs" },
        { icon: "\uf0e2", label: "sd", action: "sd" },
        { icon: "\uf0db", label: "yq", action: "yq" },
        { icon: "\uf0ac", label: "xh", action: "xh" },
        { icon: "\uf0ac", label: "mtr", action: "mtr" },
        { icon: "\uf0ac", label: "dog", action: "dog" },
        { icon: "\uf0e7", label: "hyperfine", action: "hyperfine" },
        { icon: "\uf085", label: "bandwhich", action: "bandwhich" },
        { icon: "\uf1d3", label: "go build", action: "go-build" },
        { icon: "\uf0c3", label: "go test", action: "go-test" },
        { icon: "\uf0ad", label: "go mod tidy", action: "go-tidy" },
        { icon: "\uf06e", label: "go vet", action: "go-vet" },
        { icon: "\uf085", label: "golangci-lint", action: "golangci" },
        { icon: "\uf0c3", label: "gotestsum", action: "gotestsum" },
        { icon: "\uf085", label: "air (live reload)", action: "air" },
        { icon: "\uf1d3", label: "cargo watch", action: "cargo-watch" },
        { icon: "\uf0db", label: "cargo tree", action: "cargo-tree" },
        { icon: "\uf085", label: "cargo expand", action: "cargo-expand" },
        { icon: "\uf0c3", label: "cargo nextest", action: "cargo-nextest" },
        { icon: "\uf0c3", label: "cargo deny", action: "cargo-deny" },
        { icon: "\uf0c3", label: "cargo bloat", action: "cargo-bloat" },
        { icon: "\uf06e", label: "ruff", action: "ruff" },
        { icon: "\uf0d0", label: "black", action: "black" },
        { icon: "\uf0c3", label: "mypy", action: "mypy" },
        { icon: "\uf0c3", label: "pyright", action: "pyright" },
        { icon: "\uf085", label: "pytest", action: "pytest" },
        { icon: "\uf06e", label: "eslint", action: "eslint" },
        { icon: "\uf0d0", label: "prettier", action: "prettier" },
        { icon: "\uf085", label: "biome", action: "biome" },
        { icon: "\uf0c3", label: "vitest", action: "vitest" },
        { icon: "\uf036", label: "tokei", action: "tokei" },
        { icon: "\uf036", label: "scc", action: "scc" },
        { icon: "\uf0ad", label: "terraform fmt", action: "tf-fmt" },
        { icon: "\uf085", label: "terraform validate", action: "tf-validate" },
        { icon: "\uf085", label: "terraform plan", action: "tf-plan" },
        { icon: "\uf1b2", label: "zellij", action: "zellij" },
        { icon: "\uf085", label: "btop", action: "btop" }
    ]

    PanelWindow {
        id: topBar
        anchors.top: true; anchors.left: true; anchors.right: true
        implicitHeight: theme.barHeight; color: theme.bg
        Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: theme.border }
        Row {
            anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 1
            Repeater {
                model: 3
                delegate: Item {
                    required property int index
                    readonly property int wsNum: root.currentWsNum + index
                    width: 28; height: theme.barHeight
                    readonly property bool active: I3.focusedWorkspace && wsNum === I3.focusedWorkspace.num
                    Rectangle { visible: active; anchors.centerIn: parent; width: 22; height: 18; color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.12); radius: theme.radius; border.width: 1; border.color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.35) }
                    Rectangle { visible: active; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: 16; height: 2; color: theme.accent }
                    Text { anchors.centerIn: parent; text: wsNum.toString(); font.family: theme.fontMono; font.pixelSize: 11; color: active ? theme.fg : theme.fgFaint; font.weight: active ? Font.DemiBold : Font.Normal }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: I3.dispatch("workspace number " + wsNum) }
                }
            }
        }
        Text {
            id: clockText; anchors.centerIn: parent
            property string clockStr: Qt.formatDateTime(new Date(), "ddd d MMM HH:mm")
            text: clockStr; font.family: theme.fontMono; font.pixelSize: 11; color: theme.fgMuted
            Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: clockText.clockStr = Qt.formatDateTime(new Date(), "ddd d MMM HH:mm") }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Rectangle { width: 36; height: 22; radius: theme.radius; color: nav.ethPopup ? theme.bgHover : "transparent"; anchors.verticalCenter: parent.verticalCenter; Text { anchors.centerIn: parent; text: "ETH"; font.family: theme.fontMono; font.pixelSize: 10; font.bold: true; color: nav.ethPopup ? theme.fg : theme.fgMuted } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { nav.sysPopup = false; nav.ethPopup = !nav.ethPopup } } }
            Rectangle { width: 1; height: 14; color: theme.border; anchors.verticalCenter: parent.verticalCenter }
            Rectangle { width: 36; height: 22; radius: theme.radius; color: nav.sysPopup ? theme.bgHover : "transparent"; anchors.verticalCenter: parent.verticalCenter; Text { anchors.centerIn: parent; text: "SYS"; font.family: theme.fontMono; font.pixelSize: 10; font.bold: true; color: nav.sysPopup ? theme.fg : theme.fgMuted } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { nav.ethPopup = false; nav.sysPopup = !nav.sysPopup } } }
        }
    }

    PanelWindow {
        id: ethPopup
        anchors.top: true; anchors.bottom: true; anchors.left: true; anchors.right: true
        color: "transparent"; visible: nav.ethPopup
        exclusionMode: ExclusionMode.Ignore; WlrLayershell.layer: WlrLayer.Overlay
        MouseArea { anchors.fill: parent; onClicked: nav.ethPopup = false }
        Rectangle {
            anchors.top: parent.top; anchors.right: parent.right
            anchors.topMargin: theme.barHeight + 8; anchors.rightMargin: 60
            width: 380; height: ethCol.implicitHeight + 28
            color: theme.bgCard; radius: theme.radius; border.width: 1; border.color: theme.border
            MouseArea { anchors.fill: parent; onClicked: {} }
            Column {
                id: ethCol
                anchors.fill: parent; anchors.margins: 14; spacing: 8
                Text { text: "TRAFFIC"; font.family: theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.2 }
                Row {
                    width: parent.width; spacing: 12
                    Column { width: (parent.width - 12) / 2; spacing: 2
                        Text { text: "↓ Download"; font.family: theme.fontSans; font.pixelSize: 10; color: theme.fgMuted }
                        Text { text: fmtSpeed(netState.rxSpeed); font.family: theme.fontMono; font.pixelSize: 13; font.bold: true; color: theme.success }
                        Text { text: "Total " + fmtBytes(netState.rxTotal); font.family: theme.fontMono; font.pixelSize: 9; color: theme.fgFaint }
                    }
                    Column { width: (parent.width - 12) / 2; spacing: 2
                        Text { text: "↑ Upload"; font.family: theme.fontSans; font.pixelSize: 10; color: theme.fgMuted }
                        Text { text: fmtSpeed(netState.txSpeed); font.family: theme.fontMono; font.pixelSize: 13; font.bold: true; color: theme.accent }
                        Text { text: "Total " + fmtBytes(netState.txTotal); font.family: theme.fontMono; font.pixelSize: 9; color: theme.fgFaint }
                    }
                }
                Canvas {
                    id: sparkCanvas
                    width: parent.width; height: 64
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        var rh = netState.rxHistory, th = netState.txHistory
                        if (rh.length < 2) return
                        var maxV = 1
                        for (var i = 0; i < rh.length; i++) { if (rh[i] > maxV) maxV = rh[i]; if (th[i] > maxV) maxV = th[i] }
                        var step = width / Math.max(1, rh.length - 1)
                        ctx.lineWidth = 1.2
                        ctx.strokeStyle = theme.success; ctx.beginPath()
                        for (var i = 0; i < rh.length; i++) { var x = i * step; var y = height - (rh[i] / maxV) * (height - 4) - 2; if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y) }
                        ctx.stroke()
                        ctx.strokeStyle = theme.accent; ctx.beginPath()
                        for (var i = 0; i < th.length; i++) { var x = i * step; var y = height - (th[i] / maxV) * (height - 4) - 2; if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y) }
                        ctx.stroke()
                        ctx.strokeStyle = theme.border; ctx.lineWidth = 0.5
                        ctx.beginPath(); ctx.moveTo(0, height - 1); ctx.lineTo(width, height - 1); ctx.stroke()
                    }
                    Timer { interval: 1000; running: nav.ethPopup; repeat: true; onTriggered: sparkCanvas.requestPaint() }
                }
                Rectangle { width: parent.width; height: 1; color: theme.border }
                Text { text: "NETWORK"; font.family: theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.2 }
                Repeater {
                    model: [
                        { k: "Interface", v: netState.iface }, { k: "Link", v: netState.linkState },
                        { k: "Local IP", v: netState.ip }, { k: "IPv6", v: netState.ipv6 },
                        { k: "Public IP", v: netState.publicIp }, { k: "Gateway", v: netState.gw },
                        { k: "DNS", v: netState.dns }, { k: "MTU", v: netState.mtu },
                        { k: "Ping", v: netState.ping }, { k: "Packet loss", v: netState.packetLoss },
                        { k: "MAC", v: netState.mac }
                    ]
                    delegate: Row { width: parent.width; spacing: 10; Text { text: s(modelData.k); font.family: theme.fontSans; font.pixelSize: 10; color: theme.fgMuted; width: 90 } Text { text: s(modelData.v) || "—"; font.family: theme.fontMono; font.pixelSize: 10; color: theme.fg } }
                }
                Rectangle { width: parent.width; height: 1; color: theme.border }
                Text { text: "CONNECTIONS"; font.family: theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.2 }
                Repeater {
                    model: [
                        { k: "Total sockets", v: netState.connections },
                        { k: "Routes", v: netState.routes },
                        { k: "TCP ESTABLISHED", v: netState.tcpEstablished },
                        { k: "TCP LISTEN", v: netState.tcpListen },
                        { k: "TCP TIME_WAIT", v: netState.tcpTimeWait }
                    ]
                    delegate: Row { width: parent.width; spacing: 10; Text { text: s(modelData.k); font.family: theme.fontSans; font.pixelSize: 10; color: theme.fgMuted; width: 130 } Text { text: s(modelData.v) || "—"; font.family: theme.fontMono; font.pixelSize: 10; color: theme.fg } }
                }
            }
        }
    }

    PanelWindow {
        id: sysPopup
        anchors.top: true; anchors.bottom: true; anchors.left: true; anchors.right: true
        color: "transparent"; visible: nav.sysPopup
        exclusionMode: ExclusionMode.Ignore; WlrLayershell.layer: WlrLayer.Overlay
        MouseArea { anchors.fill: parent; onClicked: nav.sysPopup = false }
        Rectangle {
            anchors.top: parent.top; anchors.right: parent.right
            anchors.topMargin: theme.barHeight + 8; anchors.rightMargin: 16
            width: 260; height: sysCol.implicitHeight + 28
            color: theme.bgCard; radius: theme.radius; border.width: 1; border.color: theme.border
            MouseArea { anchors.fill: parent; onClicked: {} }
            Column {
                id: sysCol
                anchors.fill: parent; anchors.margins: 14; spacing: 6
                Text { text: "SYSTEM"; font.family: theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.2 }
                Rectangle { width: parent.width; height: 1; color: theme.border }
                Repeater {
                    model: [
                        { k: "OS", v: sysState.os }, { k: "Kernel", v: sysState.kernel },
                        { k: "Arch", v: sysState.arch }, { k: "Host", v: sysState.host },
                        { k: "User", v: sysState.user }, { k: "Uptime", v: sysState.uptime },
                        { k: "CPU", v: sysState.cpu }, { k: "Cores", v: sysState.cores },
                        { k: "CPU Usage", v: sysState.cpuUsage }, { k: "RAM Total", v: sysState.memTotal },
                        { k: "RAM Used", v: sysState.memUsed }, { k: "Disk", v: sysState.disk }, { k: "Load", v: sysState.load }
                    ]
                    delegate: Row { width: parent.width; spacing: 10; Text { text: s(modelData.k); font.family: theme.fontSans; font.pixelSize: 10; color: theme.fgMuted; width: 72 } Text { text: s(modelData.v) || "—"; font.family: theme.fontMono; font.pixelSize: 10; color: theme.fg; elide: Text.ElideRight; width: parent.width - 82 } }
                }
            }
        }
    }

    PanelWindow {
        id: launcherRoot
        anchors.top: true; anchors.bottom: true; anchors.left: true; anchors.right: true
        color: "transparent"; exclusionMode: ExclusionMode.Ignore
        visible: nav.launcherVisible
        WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        MouseArea { anchors.fill: parent; onClicked: nav.launcherVisible = false; Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.55 } }
        Rectangle {
            id: card
            width: theme.cardWidth; height: cardHeight()
            anchors.centerIn: parent
            color: theme.bgCard; radius: theme.radius; border.width: 1; border.color: theme.border
            Behavior on height { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent }
            Column {
                anchors.fill: parent; spacing: 0
                Item {
                    width: parent.width; height: showSearch() ? 42 : 0; visible: showSearch()
                    TextInput {
                        id: launcherSearch
                        anchors.left: parent.left; anchors.leftMargin: 12
                        anchors.right: parent.right; anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        color: theme.fg; font.family: theme.fontMono; font.pixelSize: 12; clip: true
                        focus: nav.launcherVisible && showSearch()
                        selectionColor: theme.bgHover; selectedTextColor: theme.fg
                        cursorDelegate: Rectangle { width: 1; height: launcherSearch.font.pixelSize + 4; color: theme.accent; visible: launcherSearch.focus && launcherSearch.cursorVisible }
                        onVisibleChanged: { if (visible) forceActiveFocus() }
                        onTextChanged: {
                            nav.search = text
                            if (nav.view === "main") { if (text !== "") { performGlobalSearch(); fileSearchDebounce.restart() } else { globalSearchModel.clear(); nav.fileResults = [] } }
                            else if (nav.view === "apps") filterApps()
                            else if (nav.view === "style-themes") filterThemes()
                            else if (nav.view === "style-backgrounds") filterBgs()
                            else if (nav.view === "style-font-sans" || nav.view === "style-font-mono") filterFontFamilies()
                            else if (nav.view === "install-pkg") pkgDebounce.restart()
                            else if (nav.view === "install-ports") filterPorts()
                            else if (nav.view === "install-mgr") mgrDebounce.restart()
                            else if (nav.view === "update-pkg") filterInstalledPkgs()
                            else if (nav.view === "projects") rebuildProjectsList()
                        }
                        onAccepted: handleEnter()
                        Keys.onEscapePressed: { if (text !== "") text = ""; else goBack() }
                        Keys.onUpPressed: { if (nav.sel > 0) nav.sel-- }
                        Keys.onDownPressed: { var c = listCount(); if (nav.sel < c - 1) nav.sel++ }
                    }
                    Text {
                        anchors.left: parent.left; anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Search ...."
                        font.family: theme.fontMono; font.pixelSize: 12
                        color: theme.fgFaint
                        z: -1
                        visible: launcherSearch.text.length === 0
                    }
                }
                Rectangle { width: parent.width; height: showSearch() ? 1 : 0; color: theme.border; visible: showSearch() }
                ListView {
                    id: theList
                    width: parent.width; height: parent.height - (showSearch() ? 43 : 0)
                    visible: !isFormView(); interactive: true; clip: true; reuseItems: true
                    focus: visible && !showSearch(); keyNavigationEnabled: true
                    model: currentModel()
                    Keys.onEscapePressed: goBack()
                    Keys.onReturnPressed: { if (nav.sel >= 0 && nav.sel < count) activateItem(nav.sel) }
                    Keys.onEnterPressed: { if (nav.sel >= 0 && nav.sel < count) activateItem(nav.sel) }
                    Keys.onUpPressed: { if (nav.sel > 0) nav.sel-- }
                    Keys.onDownPressed: { if (nav.sel < count - 1) nav.sel++ }
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: theList.width; height: nav.view === "style-backgrounds" ? 46 : theme.rowHeight
                        color: index === nav.sel ? theme.bgHover : "transparent"
                        Rectangle { visible: index === nav.sel; width: 2; height: parent.height - 12; anchors.left: parent.left; anchors.leftMargin: 2; anchors.verticalCenter: parent.verticalCenter; color: theme.accent }
                        Row {
                            anchors.left: parent.left; anchors.leftMargin: 12
                            anchors.right: parent.right; anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter; spacing: 8
                            Item {
                                width: 28; height: 28
                                Image {
                                    visible: !!(modelData && modelData.iconSrc && modelData.iconSrc !== "")
                                    width: 24; height: 24; anchors.centerIn: parent
                                    source: (modelData && modelData.iconSrc) ? modelData.iconSrc : ""
                                    asynchronous: true; sourceSize: Qt.size(24, 24); cache: true; fillMode: Image.PreserveAspectFit
                                }
                                Text {
                                    visible: !(modelData && modelData.iconSrc && modelData.iconSrc !== "")
                                    text: (modelData && modelData.icon) ? modelData.icon : "\uf00a"
                                    font.family: theme.iconFont; font.pixelSize: 12
                                    color: index === nav.sel ? theme.fg : theme.fgMuted
                                    anchors.centerIn: parent
                                }
                                Rectangle { visible: nav.view === "style-backgrounds"; width: 40; height: 40; radius: theme.radius; color: theme.borderLight; clip: true; Image { anchors.fill: parent; source: (modelData && modelData.url) ? modelData.url : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(40, 40); cache: true } }
                                Rectangle { visible: nav.view === "style-themes"; width: 40; height: 40; radius: theme.radius; color: (modelData && modelData.bg) ? modelData.bg : theme.bgCard; border.width: 1; border.color: (modelData && modelData.accent) ? modelData.accent : theme.border; Text { anchors.centerIn: parent; text: "Aa"; font.family: theme.fontMono; font.pixelSize: 11; font.bold: true; color: (modelData && modelData.fg) ? modelData.fg : theme.fg } }
                                Text { visible: nav.view === "style-font-sans" || nav.view === "style-font-mono"; text: "Aa"; font.family: s(modelData ? modelData.family : ""); font.pixelSize: 13; color: index === nav.sel ? theme.fg : theme.fgMuted; anchors.centerIn: parent }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter; spacing: 1; width: parent.width - 90
                                Text { text: labelOf(modelData); font.family: (nav.view === "style-font-sans" || nav.view === "style-font-mono") ? s(modelData ? modelData.family : "") : theme.fontSans; font.pixelSize: 11; color: index === nav.sel ? theme.fg : theme.fgMuted; elide: Text.ElideRight; width: parent.width }
                                Text { visible: subOf(modelData).length > 0; text: subOf(modelData); font.family: theme.fontMono; font.pixelSize: 9; color: theme.fgFaint; elide: Text.ElideRight; width: parent.width }
                            }
                            Rectangle {
                                visible: nav.view === "install-pkg"
                                width: 58; height: 20; radius: theme.radius; anchors.verticalCenter: parent.verticalCenter
                                color: isInstalled(modelData ? modelData.name : "") ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.14) : "transparent"
                                border.width: 1; border.color: isInstalled(modelData ? modelData.name : "") ? theme.accent : theme.borderLight
                                Text { anchors.centerIn: parent; text: isInstalled(modelData ? modelData.name : "") ? "Update" : "Install"; font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.Medium; color: isInstalled(modelData ? modelData.name : "") ? theme.accent : theme.fgMuted }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (!modelData) return; if (isInstalled(modelData.name)) upgradePkg(modelData.name); else installPkg(modelData.name) } }
                            }
                        }
                        MouseArea { anchors.fill: parent; z: -1; hoverEnabled: true; onEntered: nav.sel = index; onClicked: { nav.sel = index; activateItem(index) } }
                    }
                }
                Item {
                    width: parent.width; height: parent.height - (showSearch() ? 43 : 0)
                    visible: !isFormView() && theList.count === 0
                    Text {
                        anchors.centerIn: parent
                        text: {
                            if (nav.view === "install-pkg") return "Type at least 2 characters to search packages"
                            if (nav.view === "install-ports") return nav.portsLoading ? "Loading ports tree…" : "Type to filter ports"
                            if (nav.view === "install-mgr") return "Type at least 2 characters to search " + s(pkgMgr.name) + " packages"
                            if (nav.view === "projects") return "No projects yet — My Files → New Project"
                            if (nav.view === "projects-myfiles") return "No files in ~/code yet"
                            if (nav.view === "projects-devtools-git") return "No git repos in ~/code"
                            if (nav.view === "projects-devtools-repos") return "No git repos in ~/code yet"
                            if (nav.view === "projects-devtools-tmux") return "No active tmux sessions"
                            if (nav.view === "projects-devtools-ssh") return "No ~/.ssh/config found"
                            if (nav.view === "projects-devtools-history") return "No shell or clipboard history"
                            return "No results"
                        }
                        font.family: theme.fontMono; font.pixelSize: 11; color: theme.fgFaint
                    }
                }

                Item {
                    width: parent.width; height: parent.height; visible: nav.view === "pin-setup"
                    focus: visible
                    onVisibleChanged: {
                        if (visible) { pinField.text = ""; nav.pinValue = ""; Qt.callLater(function() { if (pinField) pinField.forceActiveFocus() }) }
                        else { pinField.text = ""; nav.pinValue = "" }
                    }
                    Column {
                        anchors.centerIn: parent; width: parent.width - 40; spacing: 10
                        Text { text: "SET A PASSWORD"; font.family: theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.5 }
                        Text { text: "Choose a password (6+ characters)."; font.family: theme.fontMono; font.pixelSize: 10; color: theme.fgMuted; width: parent.width; wrapMode: Text.WordWrap }
                        Rectangle {
                            width: parent.width; height: 36; radius: theme.radius; color: theme.bg; border.width: 1; border.color: theme.borderLight
                            TextInput {
                                id: pinField
                                anchors.fill: parent; anchors.margins: 10
                                color: theme.fg; font.family: theme.fontMono; font.pixelSize: 12
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password
                                passwordCharacter: "•"
                                cursorDelegate: Rectangle { width: 1; height: pinField.font.pixelSize + 4; color: theme.accent; visible: pinField.focus && pinField.cursorVisible }
                                onTextChanged: nav.pinValue = text
                                onAccepted: submitPinSetup()
                            }
                        }
                        Rectangle {
                            width: parent.width; height: 30; radius: theme.radius
                            color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.12); border.width: 1; border.color: theme.accent
                            Text { anchors.centerIn: parent; text: "Save password"; font.family: theme.fontSans; font.pixelSize: 11; font.weight: Font.Medium; color: theme.accent }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: submitPinSetup() }
                        }
                    }
                }
                Item {
                    width: parent.width; height: parent.height; visible: nav.view === "pin-verify"
                    focus: visible
                    onVisibleChanged: {
                        if (visible) { pinVerifyField.text = ""; nav.pinValue = ""; Qt.callLater(function() { if (pinVerifyField) pinVerifyField.forceActiveFocus() }) }
                        else { pinVerifyField.text = ""; nav.pinValue = "" }
                    }
                    Column {
                        anchors.centerIn: parent; width: parent.width - 40; spacing: 10
                        Text { text: "ENTER PASSWORD"; font.family: theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.5 }
                        Text { text: "This action requires your password."; font.family: theme.fontMono; font.pixelSize: 10; color: theme.fgMuted; width: parent.width }
                        Rectangle {
                            width: parent.width; height: 36; radius: theme.radius; color: theme.bg; border.width: 1; border.color: theme.borderLight
                            TextInput {
                                id: pinVerifyField
                                anchors.fill: parent; anchors.margins: 10
                                color: theme.fg; font.family: theme.fontMono; font.pixelSize: 12
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password
                                passwordCharacter: "•"
                                cursorDelegate: Rectangle { width: 1; height: pinVerifyField.font.pixelSize + 4; color: theme.accent; visible: pinVerifyField.focus && pinVerifyField.cursorVisible }
                                onTextChanged: nav.pinValue = text
                                onAccepted: submitPinVerify()
                            }
                        }
                        Rectangle {
                            width: parent.width; height: 30; radius: theme.radius
                            color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.12); border.width: 1; border.color: theme.accent
                            Text { anchors.centerIn: parent; text: "Unlock"; font.family: theme.fontSans; font.pixelSize: 11; font.weight: Font.Medium; color: theme.accent }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: submitPinVerify() }
                        }
                        Text { text: "Esc to cancel"; font.family: theme.fontMono; font.pixelSize: 8; color: theme.fgFaint; anchors.horizontalCenter: parent.horizontalCenter }
                    }
                }

                Item {
                    width: parent.width; height: parent.height; visible: nav.view === "projects-settings"
                    focus: visible; onVisibleChanged: { if (visible) forceActiveFocus() }
                    Keys.onEscapePressed: goBack()
                    Flickable {
                        anchors.fill: parent; anchors.margins: 14
                        contentHeight: settingsCol.height; clip: true
                        flickableDirection: Flickable.VerticalFlick; boundsBehavior: Flickable.StopAtBounds
                        Column {
                            id: settingsCol
                            width: parent.width; spacing: 4
                            Text { text: "SETTINGS"; font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.5 }
                            Rectangle { width: parent.width; height: 1; color: theme.border }
                            Item { width: 1; height: 2 }
                            Repeater {
                                model: [
                                    { key: "editor", label: "Default Editor", value: settingsState.editor, icon: "\uf044" },
                                    { key: "terminal", label: "Default Terminal", value: settingsState.terminal, icon: "\uf120" },
                                    { key: "browser", label: "Default Browser", value: settingsState.browser, icon: "\uf0ac" },
                                    { key: "fileManager", label: "File Manager", value: settingsState.fileManager, icon: "\uf07b" },
                                    { key: "shell", label: "Default Shell", value: settingsState.shell, icon: "\uf120" },
                                    { key: "customShell", label: "Custom Shell", value: settingsState.customShell, icon: "\uf120" },
                                    { key: "pin", label: "Password (PIN)", value: settingsState.pin ? "set" : "not set", icon: "\uf023" }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    width: settingsCol.width; height: 34; radius: theme.radius
                                    color: rowMouse.containsMouse ? theme.bgHover : "transparent"
                                    border.width: 1; border.color: theme.border
                                    Row { anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                                        Text { text: s(modelData.icon); font.family: theme.iconFont; font.pixelSize: 10; color: theme.accent; anchors.verticalCenter: parent.verticalCenter }
                                        Text { text: s(modelData.label); font.family: theme.fontSans; font.pixelSize: 11; color: theme.fg; anchors.verticalCenter: parent.verticalCenter }
                                    }
                                    Text { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; text: s(modelData.value) || "(not set)"; font.family: theme.fontMono; font.pixelSize: 10; color: theme.fgMuted }
                                    MouseArea { id: rowMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: promptSetting(s(modelData.key)) }
                                }
                            }
                            Item { width: 1; height: 6 }
                            Rectangle { width: parent.width; height: 1; color: theme.border }
                            Item { width: 1; height: 3 }
                            Text { text: "~/.local/share/quickshell/settings.json"; font.family: theme.fontMono; font.pixelSize: 8; color: theme.fgFaint; width: parent.width; elide: Text.ElideRight }
                        }
                    }
                }

                Item {
                    width: parent.width; height: parent.height; visible: nav.view === "about"
                    focus: visible; onVisibleChanged: { if (visible) forceActiveFocus() }
                    Keys.onEscapePressed: goBack()
                    Flickable {
                        anchors.fill: parent; anchors.margins: 14
                        contentHeight: aboutCol.height; clip: true
                        flickableDirection: Flickable.VerticalFlick; boundsBehavior: Flickable.StopAtBounds
                        Column {
                            id: aboutCol
                            width: parent.width; spacing: 6
                            Text { text: "SYSTEM"; font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.5 }
                            Rectangle { width: parent.width; height: 1; color: theme.border }
                            Repeater {
                                model: [
                                    { k: "Operating System", v: sysState.os }, { k: "Kernel", v: sysState.kernel },
                                    { k: "Architecture", v: sysState.arch }, { k: "Hostname", v: sysState.host },
                                    { k: "User", v: sysState.user }, { k: "Shell", v: sysState.shell },
                                    { k: "Home", v: sysState.home }, { k: "Uptime", v: sysState.uptime },
                                    { k: "Boot Time", v: sysState.bootTime }, { k: "Processes", v: sysState.procs }, { k: "Timezone", v: sysState.tz }
                                ]
                                delegate: Row { width: aboutCol.width; height: 16; spacing: 8; Text { width: 110; text: s(modelData.k); font.family: theme.fontSans; font.pixelSize: 10; color: theme.fgMuted; anchors.verticalCenter: parent.verticalCenter } Text { width: parent.width - 120; text: s(modelData.v) || "—"; font.family: theme.fontMono; font.pixelSize: 10; color: theme.fg; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter } }
                            }
                            Item { width: 1; height: 3 }
                            Text { text: "HARDWARE"; font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.5 }
                            Rectangle { width: parent.width; height: 1; color: theme.border }
                            Repeater {
                                model: [
                                    { k: "CPU Model", v: sysState.cpu }, { k: "CPU Cores", v: sysState.cores },
                                    { k: "CPU Frequency", v: sysState.cpuFreq }, { k: "CPU Usage", v: sysState.cpuUsage },
                                    { k: "RAM Total", v: sysState.memTotal }, { k: "RAM Used", v: sysState.memUsed },
                                    { k: "RAM Free", v: sysState.memFree }, { k: "Swap Total", v: sysState.swapTotal },
                                    { k: "Swap Used", v: sysState.swapUsed }, { k: "Disk Used", v: sysState.diskUsed },
                                    { k: "Disk Total", v: sysState.diskTotal }, { k: "Load (1m)", v: sysState.load1 },
                                    { k: "Load (5m)", v: sysState.load5 }, { k: "Load (15m)", v: sysState.load15 }
                                ]
                                delegate: Row { width: aboutCol.width; height: 16; spacing: 8; Text { width: 110; text: s(modelData.k); font.family: theme.fontSans; font.pixelSize: 10; color: theme.fgMuted; anchors.verticalCenter: parent.verticalCenter } Text { width: parent.width - 120; text: s(modelData.v) || "—"; font.family: theme.fontMono; font.pixelSize: 10; color: theme.fg; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter } }
                            }
                            Item { width: 1; height: 3 }
                            Text { text: "NETWORK"; font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.5 }
                            Rectangle { width: parent.width; height: 1; color: theme.border }
                            Repeater {
                                model: [
                                    { k: "Interface", v: netState.iface }, { k: "Local IP", v: netState.ip },
                                    { k: "Public IP", v: netState.publicIp }, { k: "Gateway", v: netState.gw },
                                    { k: "DNS", v: netState.dns }, { k: "MAC", v: netState.mac }
                                ]
                                delegate: Row { width: aboutCol.width; height: 16; spacing: 8; Text { width: 110; text: s(modelData.k); font.family: theme.fontSans; font.pixelSize: 10; color: theme.fgMuted; anchors.verticalCenter: parent.verticalCenter } Text { width: parent.width - 120; text: s(modelData.v) || "—"; font.family: theme.fontMono; font.pixelSize: 10; color: theme.fg; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter } }
                            }
                            Item { width: 1; height: 4 }
                            Rectangle { width: parent.width; height: 1; color: theme.border }
                            Item { width: 1; height: 3 }
                            Rectangle {
                                width: parent.width; height: 34; radius: theme.radius
                                color: aboutHelpMouse.containsMouse ? theme.bgHover : "transparent"
                                border.width: 1; border.color: theme.border
                                Row { anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                                    Text { text: "\uf11c"; font.family: theme.iconFont; font.pixelSize: 10; color: theme.accent; anchors.verticalCenter: parent.verticalCenter }
                                    Column { anchors.verticalCenter: parent.verticalCenter; spacing: 1
                                        Text { text: "Keybindings & Tricks"; font.family: theme.fontSans; font.pixelSize: 11; color: theme.fg }
                                        Text { text: "Complete beginner's guide"; font.family: theme.fontMono; font.pixelSize: 8; color: theme.fgFaint }
                                    }
                                }
                                Text { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; text: "\uf054"; font.family: theme.iconFont; font.pixelSize: 9; color: theme.fgFaint }
                                MouseArea { id: aboutHelpMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { nav.sel = 0; nav.search = ""; launcherSearch.text = ""; nav.view = "help" } }
                            }
                            Item { width: 1; height: 3 }
                            Text { text: "Quickshell Launcher · Slate Edition"; font.family: theme.fontSans; font.pixelSize: 9; color: theme.fgFaint }
                        }
                    }
                }

                Item {
                    width: parent.width; height: parent.height; visible: nav.view === "help"
                    focus: visible; onVisibleChanged: { if (visible) forceActiveFocus() }
                    Keys.onEscapePressed: goBack()
                    Flickable {
                        anchors.fill: parent; anchors.margins: 14
                        contentHeight: helpCol.height; clip: true
                        flickableDirection: Flickable.VerticalFlick; boundsBehavior: Flickable.StopAtBounds
                        Column {
                            id: helpCol
                            width: parent.width; spacing: 0
                            Repeater {
                                model: helpModel
                                delegate: Item {
                                    required property var modelData
                                    required property int index
                                    width: helpCol.width; height: modelData.type === "header" ? 26 : 18
                                    Text { visible: modelData.type === "header"; anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.bottomMargin: 5; text: s(modelData.text); font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.5 }
                                    Rectangle { visible: modelData.type === "header"; anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: theme.border }
                                    Row { visible: modelData.type === "key"; anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 10
                                        Text { width: 170; text: s(modelData.key); font.family: theme.fontMono; font.pixelSize: 10; color: theme.accent; elide: Text.ElideRight }
                                        Text { width: parent.width - 180; text: s(modelData.desc); font.family: theme.fontSans; font.pixelSize: 10; color: theme.fgMuted; elide: Text.ElideRight }
                                    }
                                }
                            }
                        }
                    }
                }

                Item {
                    width: parent.width; height: parent.height; visible: nav.view === "install-git"
                    Column {
                        anchors.fill: parent; anchors.margins: 14; spacing: 10
                        Text { text: "CLONE GIT REPOSITORY"; font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.5 }
                        Rectangle { width: parent.width; height: 1; color: theme.border }
                        Rectangle {
                            width: parent.width; height: 36; radius: theme.radius; color: theme.bg; border.width: 1; border.color: theme.borderLight
                            TextInput {
                                id: gitUrlInput; anchors.fill: parent; anchors.margins: 10
                                color: theme.fg; font.family: theme.fontMono; font.pixelSize: 11; verticalAlignment: TextInput.AlignVCenter
                                focus: nav.view === "install-git"; onVisibleChanged: { if (visible) forceActiveFocus() }
                                cursorDelegate: Rectangle { width: 1; height: gitUrlInput.font.pixelSize + 4; color: theme.accent; visible: gitUrlInput.focus && gitUrlInput.cursorVisible }
                                onAccepted: { if (text.trim()) cloneRepo(text.trim()) }
                                Keys.onEscapePressed: goBack()
                                Text { anchors.fill: parent; text: "https://github.com/user/repo.git"; color: theme.fgFaint; font: parent.font; verticalAlignment: TextInput.AlignVCenter; visible: parent.text.length === 0 }
                            }
                        }
                        Rectangle {
                            width: parent.width; height: 30; radius: theme.radius
                            color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.12); border.width: 1; border.color: theme.accent
                            Text { anchors.centerIn: parent; text: "Clone"; font.family: theme.fontSans; font.pixelSize: 11; font.weight: Font.Medium; color: theme.accent }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (gitUrlInput.text.trim()) cloneRepo(gitUrlInput.text.trim()) } }
                        }
                        Text { text: "Enter to clone · Esc back"; font.family: theme.fontMono; font.pixelSize: 8; color: theme.fgFaint; anchors.horizontalCenter: parent.horizontalCenter }
                    }
                }
                Item {
                    width: parent.width; height: parent.height; visible: nav.view === "install-download"
                    Column {
                        anchors.fill: parent; anchors.margins: 14; spacing: 10
                        Text { text: "DOWNLOAD URL"; font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.5 }
                        Rectangle { width: parent.width; height: 1; color: theme.border }
                        Rectangle {
                            width: parent.width; height: 36; radius: theme.radius; color: theme.bg; border.width: 1; border.color: theme.borderLight
                            TextInput {
                                id: dlUrlInput; anchors.fill: parent; anchors.margins: 10
                                color: theme.fg; font.family: theme.fontMono; font.pixelSize: 11; verticalAlignment: TextInput.AlignVCenter
                                focus: nav.view === "install-download"; onVisibleChanged: { if (visible) forceActiveFocus() }
                                cursorDelegate: Rectangle { width: 1; height: dlUrlInput.font.pixelSize + 4; color: theme.accent; visible: dlUrlInput.focus && dlUrlInput.cursorVisible }
                                onAccepted: { if (text.trim()) downloadUrl(text.trim()) }
                                Keys.onEscapePressed: goBack()
                                Text { anchors.fill: parent; text: "https://example.com/file.tar.gz"; color: theme.fgFaint; font: parent.font; verticalAlignment: TextInput.AlignVCenter; visible: parent.text.length === 0 }
                            }
                        }
                        Rectangle {
                            width: parent.width; height: 30; radius: theme.radius
                            color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.12); border.width: 1; border.color: theme.accent
                            Text { anchors.centerIn: parent; text: "Download"; font.family: theme.fontSans; font.pixelSize: 11; font.weight: Font.Medium; color: theme.accent }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (dlUrlInput.text.trim()) downloadUrl(dlUrlInput.text.trim()) } }
                        }
                        Text { text: "Enter to download · Esc back"; font.family: theme.fontMono; font.pixelSize: 8; color: theme.fgFaint; anchors.horizontalCenter: parent.horizontalCenter }
                    }
                }
                Item {
                    width: parent.width; height: parent.height; visible: nav.view === "project-new"
                    focus: visible; clip: true
                    onVisibleChanged: { if (visible) forceActiveFocus() }
                    Column {
                        anchors.fill: parent; anchors.margins: 14; spacing: 6
                        Text { text: "NEW PROJECT"; font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.5 }
                        Rectangle { width: parent.width; height: 1; color: theme.border }
                        Item { width: 1; height: 2 }
                        Text { text: "Project name"; font.family: theme.fontSans; font.pixelSize: 10; color: theme.fgMuted }
                        Rectangle {
                            width: parent.width; height: 34; radius: theme.radius; color: theme.bg; border.width: 1; border.color: theme.borderLight
                            TextInput {
                                id: projectNameInput; anchors.fill: parent; anchors.margins: 10
                                color: theme.fg; font.family: theme.fontMono; font.pixelSize: 11; verticalAlignment: TextInput.AlignVCenter
                                focus: nav.view === "project-new"; onVisibleChanged: { if (visible) forceActiveFocus() }
                                cursorDelegate: Rectangle { width: 1; height: projectNameInput.font.pixelSize + 4; color: theme.accent; visible: projectNameInput.focus && projectNameInput.cursorVisible }
                                onTextChanged: nav.projectName = text
                                onAccepted: { if (text.trim()) createProject(text.trim(), nav.projectLang) }
                                Keys.onEscapePressed: goBack()
                                Text { anchors.fill: parent; text: "my-project"; color: theme.fgFaint; font: parent.font; verticalAlignment: TextInput.AlignVCenter; visible: parent.text.length === 0 }
                            }
                        }
                        Item { width: 1; height: 2 }
                        Text { text: "Language"; font.family: theme.fontSans; font.pixelSize: 10; color: theme.fgMuted }
                        Grid {
                            width: parent.width; columns: 5; spacing: 4
                            Repeater {
                                model: projectLangModel
                                delegate: Rectangle {
                                    required property int index
                                    required property string name
                                    width: 60; height: 24; radius: theme.radius
                                    readonly property bool selected: nav.projectLang === name
                                    color: selected ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.15) : "transparent"
                                    border.width: 1; border.color: selected ? theme.accent : theme.borderLight
                                    Text { anchors.centerIn: parent; text: name; font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.Medium; color: parent.selected ? theme.accent : theme.fgMuted }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nav.projectLang = name }
                                }
                            }
                        }
                        Item { width: 1; height: 3 }
                        Text { text: "Enter to create · Esc back"; font.family: theme.fontMono; font.pixelSize: 8; color: theme.fgFaint; anchors.horizontalCenter: parent.horizontalCenter }
                    }
                }
                Item {
                    width: parent.width; height: parent.height; visible: nav.view === "project-detail"
                    focus: visible; onVisibleChanged: { if (visible) forceActiveFocus() }
                    Keys.onEscapePressed: goBack()
                    Flickable {
                        anchors.fill: parent; anchors.margins: 12
                        contentHeight: detailCol.height; clip: true
                        flickableDirection: Flickable.VerticalFlick; boundsBehavior: Flickable.StopAtBounds
                        Column {
                            id: detailCol
                            width: parent.width; spacing: 3
                            Text { text: s(nav.projectName); font.family: theme.fontSans; font.pixelSize: 13; font.weight: Font.DemiBold; color: theme.fg }
                            Rectangle { width: parent.width; height: 1; color: theme.border }
                            Item { width: 1; height: 2 }
                            Repeater {
                                model: projectActions
                                delegate: Item {
                                    required property var modelData
                                    required property int index
                                    width: detailCol.width; height: modelData.type === "header" ? 24 : 26
                                    Item {
                                        visible: modelData.type === "header"
                                        width: detailCol.width; height: 24
                                        Text { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: s(modelData.label); font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 1.4; color: theme.fgMuted }
                                        Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: theme.border }
                                    }
                                    Rectangle {
                                        visible: modelData.type !== "header"
                                        width: parent.width; height: 24; radius: theme.radius
                                        color: rowMouse2.containsMouse ? theme.bgHover : "transparent"
                                        border.width: 1; border.color: theme.border
                                        Row { anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                                            Text { text: s(modelData.icon); font.family: theme.iconFont; font.pixelSize: 10; color: s(modelData.action) === "delete" ? theme.danger : theme.accent; anchors.verticalCenter: parent.verticalCenter }
                                            Text { text: s(modelData.label); font.family: theme.fontSans; font.pixelSize: 10; color: s(modelData.action) === "delete" ? theme.danger : theme.fg; anchors.verticalCenter: parent.verticalCenter }
                                        }
                                        MouseArea { id: rowMouse2; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: handleProjectAction(s(modelData.action)) }
                                    }
                                }
                            }
                        }
                    }
                }
                Item {
                    width: parent.width; height: parent.height; visible: nav.view === "project-scripts"
                    focus: visible; onVisibleChanged: { if (visible) forceActiveFocus() }
                    Keys.onEscapePressed: goBack()
                    Flickable {
                        anchors.fill: parent; anchors.margins: 12
                        contentHeight: scriptsCol.height; clip: true
                        flickableDirection: Flickable.VerticalFlick; boundsBehavior: Flickable.StopAtBounds
                        Column {
                            id: scriptsCol
                            width: parent.width; spacing: 4
                            Text { text: "RUN SCRIPT · " + s(nav.projectName).toUpperCase(); font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.5; width: parent.width; elide: Text.ElideRight }
                            Rectangle { width: parent.width; height: 1; color: theme.border }
                            Item { width: 1; height: 2 }
                            Repeater {
                                model: scriptsListModel
                                delegate: Rectangle {
                                    required property var modelData
                                    required property int index
                                    width: scriptsCol.width; height: 26; radius: theme.radius
                                    color: actMouse.containsMouse ? theme.bgHover : "transparent"
                                    border.width: 1; border.color: theme.border
                                    Row {
                                        anchors.left: parent.left; anchors.leftMargin: 8
                                        anchors.right: parent.right; anchors.rightMargin: 8
                                        anchors.verticalCenter: parent.verticalCenter; spacing: 6
                                        Text { text: s(modelData && modelData.name); font.family: theme.fontMono; font.pixelSize: 10; color: theme.accent; width: 120; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter }
                                        Text { text: s(modelData && modelData.source); font.family: theme.fontMono; font.pixelSize: 9; color: theme.fgFaint; width: 80; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter }
                                        Text { text: s(modelData && modelData.command); font.family: theme.fontMono; font.pixelSize: 9; color: theme.fgMuted; width: parent.width - 220; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter }
                                    }
                                    MouseArea { id: actMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: handleProjectScriptRun(s(modelData && modelData.command)) }
                                }
                            }
                        }
                    }
                }
                Item {
                    width: parent.width; height: parent.height; visible: nav.view === "project-wiki-add"
                    focus: visible; onVisibleChanged: { if (visible) forceActiveFocus() }
                    Keys.onEscapePressed: goBack()
                    Column {
                        anchors.fill: parent; anchors.margins: 14; spacing: 6
                        Text { text: "ADD WIKI · " + s(nav.projectName).toUpperCase(); font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.5; elide: Text.ElideRight; width: parent.width }
                        Rectangle { width: parent.width; height: 1; color: theme.border }
                        Item { width: 1; height: 2 }
                        Text { text: "URL (optional)"; font.family: theme.fontSans; font.pixelSize: 10; color: theme.fgMuted }
                        Rectangle {
                            width: parent.width; height: 30; radius: theme.radius; color: theme.bg; border.width: 1; border.color: theme.borderLight
                            TextInput {
                                id: wikiUrlInput; anchors.fill: parent; anchors.margins: 8
                                color: theme.fg; font.family: theme.fontMono; font.pixelSize: 10; verticalAlignment: TextInput.AlignVCenter
                                onVisibleChanged: { if (visible) forceActiveFocus() }
                                cursorDelegate: Rectangle { width: 1; height: wikiUrlInput.font.pixelSize + 4; color: theme.accent; visible: wikiUrlInput.focus && wikiUrlInput.cursorVisible }
                                Keys.onEscapePressed: goBack()
                                Keys.onTabPressed: wikiContentInput.forceActiveFocus()
                                Text { anchors.fill: parent; text: "https://..."; color: theme.fgFaint; font: parent.font; verticalAlignment: TextInput.AlignVCenter; visible: parent.text.length === 0 }
                            }
                        }
                        Item { width: 1; height: 2 }
                        Text { text: "Note text"; font.family: theme.fontSans; font.pixelSize: 10; color: theme.fgMuted }
                        Rectangle {
                            width: parent.width; height: 140; radius: theme.radius; color: theme.bg; border.width: 1; border.color: theme.borderLight
                            Flickable {
                                anchors.fill: parent; anchors.margins: 8
                                contentWidth: width; contentHeight: Math.max(height, wikiContentInput.contentHeight + 4)
                                clip: true; boundsBehavior: Flickable.StopAtBounds
                                TextEdit { id: wikiContentInput; width: parent.width; color: theme.fg; font.family: theme.fontMono; font.pixelSize: 10; wrapMode: TextEdit.Wrap; selectByMouse: true; Keys.onEscapePressed: goBack() }
                            }
                            Text { anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 8; text: "Paste note text here"; color: theme.fgFaint; font.family: theme.fontMono; font.pixelSize: 10; visible: wikiContentInput.text.length === 0 }
                        }
                        Item { width: 1; height: 2 }
                        Rectangle {
                            width: parent.width; height: 28; radius: theme.radius
                            color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.12); border.width: 1; border.color: theme.accent
                            Text { anchors.centerIn: parent; text: "Save Note"; font.family: theme.fontSans; font.pixelSize: 11; font.weight: Font.Medium; color: theme.accent }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: saveWikiNote() }
                        }
                        Text { text: "Save · Esc back · Tab moves between fields"; font.family: theme.fontMono; font.pixelSize: 8; color: theme.fgFaint; anchors.horizontalCenter: parent.horizontalCenter }
                    }
                }
                Item {
                    width: parent.width; height: parent.height; visible: nav.view === "project-input"
                    focus: visible; onVisibleChanged: { if (visible) forceActiveFocus() }
                    Keys.onEscapePressed: goBack()
                    Column {
                        anchors.fill: parent; anchors.margins: 14; spacing: 8
                        Text { text: s(nav.inputPrompt).toUpperCase(); font.family: theme.fontSans; font.pixelSize: 9; font.weight: Font.DemiBold; color: theme.fgMuted; font.letterSpacing: 1.5; elide: Text.ElideRight; width: parent.width }
                        Rectangle { width: parent.width; height: 1; color: theme.border }
                        Item { width: 1; height: 2 }
                        Rectangle {
                            width: parent.width; height: 36; radius: theme.radius; color: theme.bg; border.width: 1; border.color: theme.borderLight
                            TextInput {
                                id: inputField; anchors.fill: parent; anchors.margins: 10
                                color: theme.fg; font.family: theme.fontMono; font.pixelSize: 11; verticalAlignment: TextInput.AlignVCenter
                                onVisibleChanged: { if (visible) forceActiveFocus() }
                                cursorDelegate: Rectangle { width: 1; height: inputField.font.pixelSize + 4; color: theme.accent; visible: inputField.focus && inputField.cursorVisible }
                                onTextChanged: nav.inputValue = text
                                onAccepted: { if (text.trim()) submitInput() }
                                Keys.onEscapePressed: goBack()
                            }
                        }
                        Item { width: 1; height: 2 }
                        Rectangle {
                            width: parent.width; height: 30; radius: theme.radius
                            color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.12); border.width: 1; border.color: theme.accent
                            Text { anchors.centerIn: parent; text: "Save"; font.family: theme.fontSans; font.pixelSize: 11; font.weight: Font.Medium; color: theme.accent }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: submitInput() }
                        }
                        Item { width: 1; height: 2 }
                        Text { text: "Enter to save · Esc back"; font.family: theme.fontMono; font.pixelSize: 8; color: theme.fgFaint; anchors.horizontalCenter: parent.horizontalCenter }
                    }
                }
            }
        }
    }
}
