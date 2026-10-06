// One user theme file in ~/.config/isla/themes, watched: its text while it loads, empty once it is gone.
import Quickshell.Io

// ThemeRegistry instantiates one per file its folder model lists.
FileView {
    id: file

    required property string fileName
    required property string filePath
    property string content: ""

    path: file.filePath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: file.content = file.text()
    onLoadFailed: file.content = ""
}
