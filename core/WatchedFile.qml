import Quickshell.Io

// A file that is read when it changes on disk, and quietly empty when it is
// missing: the launcher's inputs (KDE's config files, its own) may not exist.
FileView {
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
}
