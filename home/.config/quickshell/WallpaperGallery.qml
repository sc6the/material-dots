pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: gallery
    signal close()
    required property string motionStatus
    required property string motionError
    property var wallpapers: []
    property var remoteResults: []
    property string tab: "library"
    property string message: ""
    property int page: 1
    property int pages: 1
    property string remoteQuery: ""
    property bool pendingMotion: false
    readonly property bool remote: tab === "wallhaven"
    readonly property var matches: remote ? remoteResults : wallpapers.filter(item =>
        (tab !== "motion" || item.motion) && item.name.toLowerCase().includes(search.text.trim().toLowerCase()))
    readonly property var selection: matches[grid.currentIndex] ?? null
    readonly property string wallhaven: Theme.home + "/.local/bin/graph-wallhaven"

    anchors {}
    implicitWidth: Math.min(960, (screen?.width ?? 990) - 30)
    implicitHeight: Math.min(590, (screen?.height ?? 650) - 70)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: picker.visible ? WlrLayer.Bottom : WlrLayer.Overlay
    WlrLayershell.namespace: "graph-gallery"
    WlrLayershell.keyboardFocus: picker.visible ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    color: "transparent"

    function switchTab(name: string): void {
        if (tab === name)
            return;
        tab = name;
        search.text = remote ? remoteQuery : "";
        message = "";
        grid.currentIndex = matches.length ? 0 : -1;
        grid.positionViewAtBeginning();
        if (remote && !remoteResults.length)
            browse(1, search.text);
        search.forceActiveFocus();
    }
    function browse(number: int, query: string): void {
        if (remoteSearch.running)
            return;
        message = "Looking through Wallhaven…  ( •_•)>⌐■-■";
        remoteSearch.requestedQuery = query;
        remoteSearch.exec([wallhaven, "search", "--query=" + query, "--page=" + number]);
    }
    function apply(item: var): void {
        if (!item || applyProcess.running)
            return;
        pendingMotion = !item.id && /\.(mp4|webm|mkv|mov|gif|m4v)$/i.test(item.path);
        message = item.id ? "Downloading the full-size image…"
                          : "Reading wallpaper and matching colors…";
        applyProcess.exec(item.id ? [wallhaven, "apply", item.id]
                                  : [Theme.cli, item.importFile ? "import" : "apply", item.path]);
    }
    function chooseSelected(): void { apply(selection); }
    function navigate(step: int): void {
        if (!matches.length) return;
        grid.currentIndex = Math.max(0, Math.min(matches.length - 1, grid.currentIndex + step));
        grid.positionViewAtIndex(grid.currentIndex, GridView.Contain);
    }

    onVisibleChanged: {
        if (!visible) return;
        if (!remote) search.text = "";
        catalog.running = true;
        search.forceActiveFocus();
    }

    Process {
        id: catalog
        command: [Theme.cli, "catalog"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    gallery.wallpapers = JSON.parse(text);
                    if (!gallery.remote)
                        grid.currentIndex = Math.max(0, gallery.matches.findIndex(item => item.path === Theme.palette.source));
                } catch (error) {
                    gallery.message = "Could not read the wallpaper collection.";
                }
            }
        }
        onExited: code => { if (code !== 0) gallery.message = "Could not read the wallpaper collection."; }
    }
    Process {
        id: remoteSearch
        property string requestedQuery: ""
        stderr: StdioCollector { id: remoteError }
        stdout: StdioCollector { id: remoteOutput }
        onExited: code => {
            if (code !== 0) {
                if (gallery.remote)
                    gallery.message = remoteError.text.trim() || "Could not reach Wallhaven.";
                return;
            }
            try {
                const results = JSON.parse(remoteOutput.text);
                gallery.remoteResults = results.results;
                gallery.remoteQuery = remoteSearch.requestedQuery;
                gallery.page = results.page;
                gallery.pages = results.pages;
                if (gallery.remote) {
                    grid.currentIndex = gallery.remoteResults.length ? 0 : -1;
                    grid.positionViewAtBeginning();
                    gallery.message = gallery.remoteResults.length ? "" : "No results  (｡•́︿•̀｡)";
                }
            } catch (error) {
                if (gallery.remote) gallery.message = "Could not read the Wallhaven results.";
            }
        }
    }

    Process {
        id: applyProcess
        stderr: StdioCollector { id: applyError }
        onExited: code => {
            if (code === 0) {
                Theme.refresh();
                if (gallery.pendingMotion) {
                    Theme.motionPaused = false;
                    gallery.switchTab("motion");
                }
                gallery.message = "Wallpaper applied  (ﾉ◕ヮ◕)ﾉ*:･ﾟ✧";
                catalog.running = true;
            } else {
                gallery.message = applyError.text.trim() || "Could not apply this image.";
            }
        }
    }

    FileDialog {
        id: picker
        title: "Choose a wallpaper"
        nameFilters: ["Wallpapers (*.png *.jpg *.jpeg *.webp *.avif *.bmp *.tif *.tiff *.mp4 *.webm *.mkv *.mov *.gif *.m4v)",
                      "Images (*.png *.jpg *.jpeg *.webp *.avif *.bmp *.tif *.tiff)",
                      "Animation (*.mp4 *.webm *.mkv *.mov *.gif *.m4v)"]
        onAccepted: gallery.apply({path: decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, "")), importFile: true})
    }

    GlassPanel {
        anchors.fill: parent
        dense: true
        clip: true
        Keys.onEscapePressed: gallery.close()

        ColumnLayout {
            anchors { fill: parent; margins: 21 }
            spacing: 13
            RowLayout {
                Layout.fillWidth: true
                ConsoleHeading {
                    Layout.fillWidth: true
                    title: "WALLPAPER GALLERY"
                    mood: gallery.remote ? "( •_•)>⌐■-■" : gallery.tab === "motion" ? "ヾ(⌐■_■)ノ♪" : "(=^･ω･^=)"
                }
                GraphButton { text: "󰉋  Open file…"; onClicked: picker.open() }
                GraphButton { text: "×"; Accessible.name: "Close gallery"; onClicked: gallery.close() }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 5
                GraphButton { text: "[ Library ]"; selected: gallery.tab === "library"; onClicked: gallery.switchTab("library") }
                GraphButton { text: "[ Wallhaven ]"; selected: gallery.remote; onClicked: gallery.switchTab("wallhaven") }
                GraphButton { text: "[ Motion ]"; selected: gallery.tab === "motion"; onClicked: gallery.switchTab("motion") }
                Item { Layout.fillWidth: true }
                GraphButton {
                    visible: gallery.tab === "motion" && !!Theme.palette.motion
                    text: Theme.motionPaused ? "󰐊  Resume motion" : "󰏤  Pause motion"
                    onClicked: Theme.motionPaused = !Theme.motionPaused
                }
                GraphButton {
                    visible: gallery.tab === "motion"
                    text: "Mixkit loops ↗"
                    onClicked: Qt.openUrlExternally("https://mixkit.co/free-stock-video/loop/")
                }
                GraphButton {
                    visible: gallery.tab === "motion"
                    text: "Pexels loops ↗"
                    onClicked: Qt.openUrlExternally("https://www.pexels.com/search/videos/loop/")
                }
            }

            ConsoleRule {
                Layout.fillWidth: true
                section: gallery.remote ? "WALLHAVEN" : gallery.tab === "motion" ? "MOTION LIBRARY" : "LOCAL LIBRARY"
            }

            RowLayout {
                Layout.fillWidth: true
                GraphText { text: ">"; color: Theme.accent; font.bold: true }
                TextField {
                    id: search
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    placeholderText: gallery.remote ? "Search Wallhaven…  e.g. pastel landscape" : "Filter " + (gallery.tab === "motion" ? "motion wallpapers…" : "wallpapers…")
                    color: Theme.ink
                    placeholderTextColor: Theme.muted
                    selectionColor: Theme.wash
                    selectedTextColor: Theme.ink
                    font.family: Theme.family
                    font.pixelSize: 16
                    padding: 10
                    background: Rectangle {
                        color: Theme.surface
                        border.color: search.activeFocus ? Theme.accent : Theme.line
                        radius: Theme.cornerRadius
                    }
                    onTextChanged: if (!gallery.remote) grid.currentIndex = gallery.matches.length ? 0 : -1
                    onAccepted: gallery.remote ? gallery.browse(1, search.text) : gallery.chooseSelected()
                    Keys.onDownPressed: { grid.forceActiveFocus(); gallery.navigate(0); }
                }
                GraphButton {
                    visible: gallery.remote
                    text: remoteSearch.running ? "Searching…" : "󰍉  Search"
                    enabled: !remoteSearch.running
                    onClicked: gallery.browse(1, search.text)
                }
            }

            GridView {
                id: grid
                Layout.fillWidth: true
                Layout.fillHeight: true
                readonly property int columns: Math.max(1, Math.floor(width / 285))
                cellWidth: width / columns
                cellHeight: Math.round(cellWidth * .66) + 35
                reuseItems: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: gallery.matches
                ScrollBar.vertical: ScrollBar {}
                Keys.onLeftPressed: gallery.navigate(-1)
                Keys.onRightPressed: gallery.navigate(1)
                Keys.onUpPressed: gallery.navigate(-columns)
                Keys.onDownPressed: gallery.navigate(columns)
                Keys.onReturnPressed: gallery.chooseSelected()
                Keys.onEnterPressed: gallery.chooseSelected()
                Keys.onEscapePressed: gallery.close()

                delegate: Rectangle {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool current: modelData.id
                        ? (Theme.palette.source || "").split("/").pop().startsWith("Wallhaven " + modelData.id + ".")
                        : modelData.path === Theme.palette.source
                    readonly property bool selected: GridView.isCurrentItem
                    width: grid.cellWidth - 10
                    height: grid.cellHeight - 10
                    radius: Theme.cornerRadius
                    color: selected || hover.hovered ? Theme.wash : Theme.surface
                    border.color: current || selected ? Theme.accent : Theme.line
                    border.width: selected ? 2 : 1

                    Rectangle {
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 5 }
                        height: parent.height - 42
                        radius: Theme.cornerRadius
                        color: Theme.paper
                        clip: true
                        Image {
                            anchors.fill: parent
                            source: card.modelData.url
                            sourceSize.width: 420
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                        }
                        Rectangle {
                            visible: card.current || card.modelData.motion === true
                            color: Theme.sheet
                            border.color: Theme.line
                            radius: Theme.cornerRadius
                            anchors { top: parent.top; right: parent.right; margins: 7 }
                            width: currentLabel.implicitWidth + 14
                            height: 23
                            GraphText { id: currentLabel; anchors.centerIn: parent; text: card.current
                                ? (card.modelData.motion ? (gallery.motionStatus === "playing" ? "[ LIVE ]" :
                                   gallery.motionStatus === "paused" ? "[ PAUSED ]" : gallery.motionStatus === "error" ? "[ ERROR ]" : "[ LOADING ]") : "[ ACTIVE ]")
                                : "[ LOOP ]"; color: Theme.accent; font.pixelSize: 11 }
                        }
                    }

                    GraphText {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
                        text: card.modelData.name
                        elide: Text.ElideRight
                    }
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        onTapped: { grid.currentIndex = card.index; grid.forceActiveFocus(); }
                        onDoubleTapped: gallery.apply(card.modelData)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 5
                GraphButton {
                    visible: gallery.remote
                    text: "‹"
                    Accessible.name: "Previous result page"
                    enabled: gallery.page > 1 && !remoteSearch.running
                    onClicked: gallery.browse(gallery.page - 1, gallery.remoteQuery)
                }
                GraphText { visible: gallery.remote; text: gallery.page + " / " + Math.max(1, gallery.pages); color: Theme.muted }
                GraphButton {
                    visible: gallery.remote
                    text: "›"
                    Accessible.name: "Next result page"
                    enabled: gallery.page < gallery.pages && !remoteSearch.running
                    onClicked: gallery.browse(gallery.page + 1, gallery.remoteQuery)
                }
                GraphText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    color: Theme.muted
                    text: gallery.motionError && gallery.tab !== "wallhaven" ? "└─ VIDEO  " + gallery.motionError
                        : (gallery.message || (gallery.remote ? "└─ Wallhaven · Public images"
                        : gallery.tab === "motion" && !gallery.matches.length
                            ? "Open a downloaded video or GIF  (づ｡◕‿‿◕｡)づ"
                            : "└─ " + gallery.matches.length + " wallpapers  │  ↑ ↓ ← → Select  ·  Enter Apply"))
                }
                GraphButton {
                    visible: gallery.remote && !!gallery.selection
                    text: "Source ↗"
                    onClicked: Qt.openUrlExternally(gallery.selection.pageUrl)
                }
                Repeater {
                    model: gallery.remote ? [] : [Theme.surface, Theme.wash, Theme.accent, Theme.second]
                    Rectangle { required property color modelData; width: 14; height: 14; radius: Theme.cornerRadius; color: modelData; border.color: Theme.line }
                }
                GraphButton {
                    text: applyProcess.running ? "Applying…" : gallery.remote ? "Download & apply" : "Apply wallpaper"
                    enabled: gallery.selection !== null && !applyProcess.running
                    selected: enabled
                    onClicked: gallery.chooseSelected()
                }
            }
        }
    }
}
