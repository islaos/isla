# The fake rclone's two Google accounts: their quotas and the folders and files their Drive starts with.
KIB, MIB, GIB, TIB = 1 << 10, 1 << 20, 1 << 30, 1 << 40

# OAuth client of the seeded remotes, so a connect reuses it as the core does with a real one.
CLIENT = {
    "client_id": "202264815644-isla0fake0sandbox.apps.googleusercontent.com",
    "client_secret": "GOCSPX-IslaFakeSandboxSecret",
}

# remote -> total, used (Drive), other (Gmail and Photos), as `rclone about` reports them.
QUOTAS = {
    "gdrive-pessoal": (5 * TIB, int(29.7 * GIB), 405 * GIB),
    "gdrive-trabalho": (2 * TIB, int(318.6 * GIB), int(41.2 * GIB)),
}
# A Google account connected in the fake: 15 GB of free storage.
NEW_QUOTA = (15 * GIB, 0, int(2.1 * GIB))

# remote -> root folder -> (its modification time, [(path, size or None for a Google document)]).
# Pessoal's are the 14 real root folder names of the mock.
TREES = {
    "gdrive-pessoal": {
        "Arquivos": ("2026-10-30 18:22", [("contrato_aluguel.pdf", 482 * KIB), ("rg_frente_verso.jpg", 1204 * KIB)]),
        "Documents": ("2026-11-02 21:40", [("Curriculo 2026.pdf", 188 * KIB), ("Planilha de gastos", None)]),
        "Google AI Studio": ("2026-09-03 11:15", [("Prompt sem titulo", None)]),
        "Google Meet": ("2026-10-21 16:02", [("Recordings/Reuniao 2026-10-21.mp4", 412 * MIB)]),
        "Movies": ("2026-07-12 22:48", [("Aftersun (2022).mkv", 2150 * MIB), ("Past Lives (2023).mkv", 1890 * MIB)]),
        "Music": ("2026-06-02 09:30", [("Caetano Veloso/Transa/01 You Don't Know Me.flac", 31 * MIB)]),
        "Projects": ("2026-11-03 10:05", [("isla/roadmap.md", 6 * KIB), ("isla/logo.svg", 14 * KIB)]),
        "RPG": ("2026-08-18 20:10", [("Tormenta20 Livro Basico.pdf", 96 * MIB), ("Ficha Kira.pdf", 340 * KIB)]),
        "Records": ("2026-10-07 14:41", [("exame_sangue_2026.pdf", 720 * KIB)]),
        "Saved from Chrome": ("2026-03-09 19:03", [("boleto_condominio_marco.pdf", 96 * KIB)]),
        "Software": ("2026-05-26 08:55", [("nixos-minimal-25.05-x86_64.iso", 1210 * MIB)]),
        "Steam": ("2026-02-14 23:12", [("screenshots/hades_ii_0001.png", 3 * MIB)]),
        "Faculdade": ("2026-10-29 17:20", [("Calculo II/lista_03.pdf", 410 * KIB), ("Calculo II/Resumo", None)]),
        "notes": ("2026-11-03 08:02", [("todo.md", 812), ("Ideias", None)]),
    },
    "gdrive-trabalho": {
        "Clientes": ("2026-10-31 15:20", [("Acme/proposta_2027.pdf", 1640 * KIB), ("Acme/Escopo", None)]),
        "Contratos": ("2026-09-18 10:00", [("contrato_prestacao_servicos.pdf", 520 * KIB)]),
        "Financeiro": ("2026-11-01 09:12", [("Fluxo de caixa 2026", None), ("notas/nf_0412.xml", 9 * KIB)]),
        "Reunioes": ("2026-10-28 18:30", [("Gravacoes/kickoff.mp4", 655 * MIB)]),
        "Relatorios": ("2026-10-15 12:44", [("Q3 2026.pdf", 2300 * KIB)]),
    },
}

# What `lsjson` reports for a Google document (rclone exports it as .docx).
GDOC_SUFFIX = ".docx"
GDOC_MIME = "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
