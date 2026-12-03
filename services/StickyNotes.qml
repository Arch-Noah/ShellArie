// Adapté de Nebula (modules/services/ServiceNotes.qml) par iamSt3el,
// https://github.com/iamSt3el/Nebula, sous licence GPL-3.0.
// Post-it du bord de l'écran, enregistrés dans ~/.local/state/shellarie/notes.json.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.utils

Singleton {
    id: root

    readonly property string path: `${Paths.shellarieState}/notes.json`
    readonly property var colors: ({
            butter: "#f1d99a",
            sage: "#c9d6a3",
            blush: "#efb9ad",
            sky: "#b7cfe6",
            lilac: "#d3c5ea",
            sand: "#e4d3bd"
        })
    readonly property var colorKeys: ["butter", "sage", "blush", "sky", "lilac", "sand"]
    // Réglages (valeurs par défaut de Nebula)
    // Bord par défaut : "L" (gauche) ou "R" (droite)
    readonly property string defaultSide: "L"
    // Écrans des notes, par ordre de préférence (nom Hyprland ou modèle) ;
    // le premier connecté l'emporte, sinon le premier écran disponible
    readonly property var preferredScreens: ["PHL 325M8C"]
    readonly property int maxNotes: 5
    readonly property var screen: {
        for (const want of root.preferredScreens) {
            const s = Quickshell.screens.find(x => x.name === want || x.model === want);
            if (s)
                return s;
        }
        return Quickshell.screens[0] ?? null;
    }
    // Une note vide bloque la création d'une nouvelle ; au-delà de maxNotes, la plus ancienne part
    // (sa copie Markdown reste dans ~/Notes, voir NotesExport)
    readonly property var emptyNote: root.notes.find(n => root.isEmpty(n)) ?? null
    readonly property bool canAdd: root.emptyNote === null
    // stacked : onglets empilés ; sinon chaque note garde sa hauteur libre
    readonly property bool stacked: true
    // anchorAt : "top", "middle" ou "bottom"
    readonly property string anchorAt: "top"
    readonly property int offset: 200
    readonly property int gap: 12
    readonly property int cardWidth: 340
    readonly property string displayFont: "Titan One"
    readonly property string bodyFont: "Rubik"

    property var notes: []
    property bool loaded: false
    property string openId: ""

    signal requestOpen(string id)

    function uid() {
        return Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36);
    }

    function find(id) {
        return root.notes.find(n => n.id === id) ?? null;
    }

    function copy(n) {
        return Object.assign({}, n, {
            todo: n.todo.map(t => t.slice())
        });
    }

    function mutate(id, fn) {
        let hit = false;
        root.notes = root.notes.map(n => {
            if (n.id !== id)
                return n;
            hit = true;
            const c = root.copy(n);
            fn(c);
            return c;
        });
        if (hit)
            save.restart();
    }

    function isEmpty(n) {
        const title = (n.title ?? "").trim();
        return (title === "" || title === "New note") && (n.body ?? "").trim() === "" && n.todo.length === 0;
    }

    // Renvoie la note vide existante au lieu d'en créer une ; à la limite, retire la plus ancienne
    function add(side, y) {
        if (root.emptyNote)
            return root.emptyNote.id;
        if (root.notes.length >= root.maxNotes) {
            NotesExport.sync([root.notes[0]], root.isEmpty);
            root.remove(root.notes[0].id);
        }
        side = side ?? root.defaultSide;
        const onSide = root.notes.filter(n => n.side === side).map(n => n.y);
        const n = {
            id: root.uid(),
            c: root.colorKeys[root.notes.length % root.colorKeys.length],
            title: "New note",
            body: "",
            todo: [],
            at: Date.now(),
            created: Date.now(),
            side: side,
            y: y ?? (onSide.length ? Math.min(0.88, Math.max(...onSide) + 0.09) : 0.22)
        };
        root.notes = root.notes.concat([n]);
        save.restart();
        return n.id;
    }

    function update(id, patch) {
        root.mutate(id, n => {
            Object.assign(n, patch);
            if (!("side" in patch) && !("y" in patch))
                n.at = Date.now();
        });
    }

    function relayout(next, side) {
        const row = next.filter(o => o.side === side).sort((a, b) => a.y - b.y);
        row.forEach((o, i) => o.y = (i + 1) / (row.length + 1));
        root.notes = next;
        save.restart();
    }

    function place(id, side, y) {
        if (!root.find(id))
            return;
        root.relayout(root.notes.map(n => n.id === id ? Object.assign(root.copy(n), {
                side: side,
                y: y
            }) : root.copy(n)), side);
    }

    function moveAll(side) {
        root.relayout(root.notes.map(n => Object.assign(root.copy(n), {
                side: side
            })), side);
    }

    function remove(id) {
        root.notes = root.notes.filter(n => n.id !== id);
        if (root.openId === id)
            root.openId = "";
        save.restart();
    }

    function setTodo(id, index, done) {
        root.mutate(id, n => {
            if (!n.todo[index])
                return;
            n.todo[index][1] = done;
            n.at = Date.now();
        });
    }

    function addTodo(id, text) {
        if (text.trim() === "")
            return;
        root.mutate(id, n => {
            n.todo = n.todo.concat([[text.trim(), false]]);
            n.at = Date.now();
        });
    }

    function removeTodo(id, index) {
        root.mutate(id, n => n.todo = n.todo.filter((_, i) => i !== index));
    }

    function ago(ms) {
        const m = Math.round((Date.now() - ms) / 60000);
        if (m < 1)
            return "just now";
        if (m < 60)
            return m + " min ago";
        const d = new Date(ms), now = new Date();
        if (d.toDateString() === now.toDateString())
            return "today " + Qt.formatTime(d, "hh:mm");
        const y = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1);
        if (d.toDateString() === y.toDateString())
            return "yesterday";
        return Qt.formatDate(d, "d MMM");
    }

    Timer {
        id: save
        interval: 600
        onTriggered: {
            store.setText(JSON.stringify({
                v: 1,
                notes: root.notes
            }, null, 1));
            NotesExport.sync(root.notes, root.isEmpty);
        }
    }

    Connections {
        target: NotesExport
        function onFileAssigned(id, file) {
            root.mutate(id, n => n.file = file);
        }
    }

    FileView {
        id: store

        path: root.path
        blockLoading: false
        onLoaded: {
            if (root.loaded)
                return;
            try {
                const d = JSON.parse(text());
                root.notes = Array.isArray(d.notes) ? d.notes : [];
            } catch (e) {
                root.notes = [];
            }
            root.loaded = true;
            NotesExport.sync(root.notes, root.isEmpty);
        }
        onLoadFailed: {
            root.notes = [];
            root.loaded = true;
        }
    }

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Paths.shellarieState])

    IpcHandler {
        target: "notes"

        function add(): void {
            root.requestOpen(root.add());
        }

        function close(): void {
            root.openId = "";
        }
    }

    GlobalShortcut {
        name: "note"
        description: "Add a sticky note on the screen edge"
        onPressed: root.requestOpen(root.add())
    }
}
