# The structural rules the checker runs and what each one measures.
STRUCTURE_RULES = [
    "file-size",
    "function-size",
    "complexity",
    "params",
    "nesting",
    "duplicates",
    "loose-files",
    "subdirs",
    "naming",
    "header",
    "folder-readme",
]

RULE_HELP = {
    "file-size": "code lines per source file, limit `code_lines`",
    "function-size": "code lines per function, limit `function_lines`",
    "complexity": "cyclomatic complexity per function, limit `complexity`",
    "params": "parameters per function, limit `max_params`",
    "nesting": "control flow nesting depth per function, limit `max_nesting`",
    "duplicates": "lines inside a block of `duplicate_window` identical lines found elsewhere",
    "loose-files": "non-hidden files directly in one directory, limit `loose_files`",
    "subdirs": "visible subdirectories directly in one directory, limit `subdirs`",
    "naming": "kebab-case (QML and JSX PascalCase; Rust, Go, Python snake_case)",
    "header": "source file must open with a one-line comment saying what it does",
    "folder-readme": "directory must hold a README.md: a `# Title`, then a purpose line",
}
