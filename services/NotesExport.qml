//! Copie chaque post-it non vide en Markdown dans ~/Notes, un fichier par note, renommé avec son titre.
//! Le dossier est une archive : aucun fichier n'y est jamais supprimé ni écrasé par un autre.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

Singleton {
    id: root

    readonly property string dir: Quickshell.env("SHELLARIE_NOTES_DIR") || `${Paths.home}/Notes`
    property var taken: ({})
    property var written: ({})
    property bool listed: false
    property var pending: null

    signal fileAssigned(string id, string file)

    /// Nom de fichier voulu pour une note : son titre nettoyé, ou sa date de création à défaut.
    function baseName(note) {
        const title = (note.title ?? "").replace(/[\/\\\u0000-\u001f]/g, " ").replace(/\s+/g, " ").trim().slice(0, 80);
        if (title !== "" && title !== "New note" && !title.startsWith("."))
            return title;
        return "Note " + Qt.formatDateTime(new Date(note.created ?? note.at), "yyyy-MM-dd HH-mm");
    }

    /// Contenu Markdown d'une note : titre, texte puis cases à cocher.
    function toMarkdown(note) {
        const lines = ["# " + root.baseName(note), ""];
        if ((note.body ?? "").trim() !== "")
            lines.push(note.body.trim(), "");
        for (const t of note.todo)
            lines.push((t[1] ? "- [x] " : "- [ ] ") + t[0]);
        return lines.join("\n").trim() + "\n";
    }

    /// Premier nom libre dans le dossier pour cette note, en gardant son fichier actuel s'il convient.
    function uniqueName(base, ownFile) {
        for (let i = 1; ; i++) {
            const name = (i === 1 ? base : `${base} (${i})`) + ".md";
            if (name === ownFile || !root.taken[name])
                return name;
        }
    }

    /// Écrit (et renomme au besoin) les notes non vides dont le contenu a changé depuis la dernière copie.
    function sync(notes, isEmpty) {
        if (!root.listed) {
            root.pending = { notes: notes, isEmpty: isEmpty };
            return;
        }
        for (const note of notes) {
            if (isEmpty(note))
                continue;
            const md = root.toMarkdown(note);
            const name = root.uniqueName(root.baseName(note), note.file ?? "");
            if (root.written[note.id] === name + "\n" + md)
                continue;
            root.writeNote(note.file ?? "", name, md);
            root.written[note.id] = name + "\n" + md;
            if (name !== note.file)
                root.fileAssigned(note.id, name);
        }
    }

    /// Lance l'écriture d'un fichier, après avoir renommé l'ancien sans jamais en écraser un autre.
    function writeNote(oldName, newName, md) {
        const next = Object.assign({}, root.taken);
        next[newName] = true;
        root.taken = next;
        Quickshell.execDetached(["sh", "-c",
            'mkdir -p "$1" && cd "$1" || exit 1; '
            + 'if [ "$2" != "$3" ]; then [ -e "$3" ] && exit 1; [ -n "$2" ] && [ -e "$2" ] && mv -n -- "$2" "$3"; fi; '
            + 'printf "%s" "$4" > "$3"',
            "sh", root.dir, oldName, newName, md]);
    }

    Process {
        running: true
        command: ["sh", "-c", 'ls -1A -- "$1" 2>/dev/null; true', "sh", root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                const names = {};
                for (const n of this.text.split("\n"))
                    if (n !== "")
                        names[n] = true;
                root.taken = names;
                root.listed = true;
                if (root.pending)
                    root.sync(root.pending.notes, root.pending.isEmpty);
                root.pending = null;
            }
        }
    }
}
