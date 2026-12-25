// The mock's four notifications for isladevnotif, and the notify-send line that sends one.
.pragma library

const samples = [
    {
        summary: "Ana",
        body: "o deploy passou? queria subir a release antes da daily",
        appName: "WhatsApp",
        desktopEntry: "isla-whatsapp",
        age: 0,
    },
    {
        summary: "#plataforma",
        body: "Bruno: build verde no main, staging liberado",
        appName: "Slack",
        desktopEntry: "isla-slack",
        age: 0,
    },
    {
        summary: "PR #482 aprovado",
        body: "Diego: pode fazer o merge do retry no webhook",
        appName: "GitHub",
        desktopEntry: "",
        age: 2,
    },
    {
        summary: "Atualizações prontas",
        body: "12 pacotes, reinicie quando puder",
        appName: "Sistema",
        desktopEntry: "",
        age: 5,
    },
];

// One notify-send line for sample i, marked with its index.
function inboxLine(s, i) {
    const own = s.desktopEntry !== "";
    const args = [
        "notify-send",
        "--app-name=" + s.appName,
        "--hint=boolean:x-isla-quiet:true",
        "--hint=int:x-isla-dev-inbox:" + i,
    ];
    if (own) args.push("--hint=string:desktop-entry:" + s.desktopEntry, "--hint=string:x-isla-reply:dev:" + s.summary);
    return args
        .concat(["--", s.summary, s.body])
        .map((a) => "'" + a.replace(/'/g, "'\\''") + "'")
        .join(" ");
}
