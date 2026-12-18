pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Suivi en direct de yay -Syu. Les confirmations du terminal restent manuelles.
Singleton {
    id: root

    property bool open: false
    property bool running: false
    property bool cancelRequested: false
    property bool waitingForConfirmation: false
    property bool waitingForPassword: false
    property string status: "idle" // idle, running, success, failed, cancelled
    property string stage: ""
    property string prompt: ""
    property string lastOutput: ""
    property string outputBuffer: ""
    property var log: []
    property int step: 0
    property int totalSteps: 0

    readonly property real progress: status === "success" ? 1 : totalSteps > 0
        ? Math.min(0.98, (step / totalSteps) * 0.9 + (running ? 0.08 : 0))
        : (running ? -1 : 0)

    function start(): void {
        if (root.running)
            return;
        root.log = [];
        root.lastOutput = "";
        root.outputBuffer = "";
        root.cancelRequested = false;
        root.stage = "Préparation de yay";
        root.prompt = "";
        root.waitingForConfirmation = false;
        root.waitingForPassword = false;
        root.step = 0;
        root.totalSteps = 0;
        root.status = "running";
        root.open = true;
        updateProcess.running = true;
    }

    function appendLine(raw: string): void {
        let line = raw.replace(/\u001b\[[0-9;]*[A-Za-z]/g, "").trim();
        if (!line)
            return;
        root.lastOutput = line;
        root.log = root.log.concat([line]).slice(-80);

        const steps = line.match(/\[(\d+)\s*\/\s*(\d+)\]/);
        if (steps) {
            root.step = Number(steps[1]);
            root.totalSteps = Number(steps[2]);
        }
        const lower = line.toLowerCase();
        if (/checking.*(key|package|integrity)|checking keys|verifying/.test(lower))
            root.stage = "Vérification des paquets";
        else if (/downloading|retrieving|\bhttp\b/.test(lower))
            root.stage = "Téléchargement";
        else if (/resolving dependencies|looking for conflicting/.test(lower))
            root.stage = "Résolution des dépendances";
        else if (/installing|upgrading|reinstalling|removing/.test(lower))
            root.stage = "Installation des paquets";
        else if (/building|making package|starting build|\bmakepkg\b/.test(lower))
            root.stage = "Compilation des paquets AUR";
        else if (/synchroniz|database/.test(lower))
            root.stage = "Synchronisation des dépôts";
        else if (/there is nothing to do|nothing to do/.test(lower))
            root.stage = "Aucune mise à jour disponible";

        if (/password.*for .*:/i.test(line)) {
            root.prompt = line;
            root.waitingForConfirmation = true;
            root.waitingForPassword = true;
            root.stage = "Mot de passe sudo requis";
        } else if (/\[[Yy]\/[Nn]\]/.test(line)
                || /\[(?:yes|no)\]/i.test(line)
                || /proceed\?.*\[[Yy]\/[Nn]\]|continue\?.*\[[Yy]\/[Nn]\]/.test(line)) {
            root.prompt = line;
            root.waitingForConfirmation = true;
            root.waitingForPassword = false;
            root.stage = "Confirmation requise";
        }
    }

    function feedOutput(chunk: string): void {
        root.outputBuffer += chunk;
        const lines = root.outputBuffer.split(/[\r\n]+/);
        root.outputBuffer = lines.pop() ?? "";
        lines.forEach(line => root.appendLine(line));
        // yay/sudo prompts often omit the line ending, so inspect the live tail too.
        if (/\[[Yy]\/[Nn]\]|\[(?:yes|no)\]/i.test(root.outputBuffer)
                || /password.*for .*:/i.test(root.outputBuffer)) {
            root.appendLine(root.outputBuffer);
            root.outputBuffer = "";
        }
    }

    function flushOutput(): void {
        if (root.outputBuffer !== "") {
            root.appendLine(root.outputBuffer);
            root.outputBuffer = "";
        }
    }

    function answer(yes: bool): void {
        if (!root.running || !root.waitingForConfirmation)
            return;
        root.waitingForConfirmation = false;
        root.waitingForPassword = false;
        root.prompt = "";
        updateProcess.write(yes ? "y\n" : "n\n");
        if (!yes)
            root.stage = "Annulation demandée";
    }

    function answerPassword(password: string): void {
        if (!root.running || !root.waitingForConfirmation || password.length === 0)
            return;
        root.waitingForConfirmation = false;
        root.waitingForPassword = false;
        root.prompt = "";
        updateProcess.write(password + "\n");
    }

    function cancel(): void {
        if (root.running) {
            root.cancelRequested = true;
            updateProcess.running = false;
        }
    }

    Process {
        id: updateProcess
        command: ["script", "-qefc", "yay -Syu", "/dev/null"]
        stdinEnabled: true
        environment: ({ LANG: "C.UTF-8", LC_ALL: "C.UTF-8", TERM: "xterm-256color", PAGER: "cat", GIT_PAGER: "cat" })
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => root.feedOutput(data)
        }
        stderr: SplitParser {
            splitMarker: ""
            onRead: data => root.feedOutput(data)
        }
        onStarted: root.running = true
        onExited: code => {
            root.flushOutput();
            root.running = false;
            root.waitingForConfirmation = false;
            root.waitingForPassword = false;
            root.prompt = "";
            if (code === 0) {
                root.status = "success";
                root.stage = "Mise à jour terminée";
                root.step = root.totalSteps;
            } else if (root.status === "running") {
                root.status = root.cancelRequested ? "cancelled" : "failed";
                root.stage = root.cancelRequested ? "Mise à jour interrompue" : "Échec de la mise à jour (code " + code + ")";
            }
        }
    }
}
