# Print sheet

Printing from Isla Files: choosing a printer and its options, and following each job to the end.

`PrintController` holds the state; the sheet and its rows read it. Each file becomes one job. Printers, options and job states come from the Rust process, which talks to CUPS.

<!-- pages:start -->

## Small folders

- `lists/`: The lists of printers, files and started jobs, and their rows.
- `options/`: The option rows: copies, pages, paper, and the group that shows them.

## Files

- `PrintBody.qml`: Print sheet body: the scrolling sections for printer, options, files and jobs.
- `PrintController.qml`: Print state and work: the files, CUPS printers and options, the chosen settings and the started jobs.
- `PrintFooter.qml`: Print sheet footer: the error or hold note, then Close and Print.
- `PrintHeader.qml`: Print sheet header: the printer badge, the title, what is being printed and a close button.
- `PrintSection.qml`: Small bold heading over one section of the print sheet (Printer, Options, Files, Jobs).
- `PrintSegmented.qml`: Segmented control picking one of a few options, for the print and scan sheets.
- `PrintSheet.qml`: Print sheet: picks a CUPS printer and options over IPP and follows each job to the end.
- `print-names.js`: Readable names for IPP keywords and states, page-range checks and job ends, for the print sheet.
- `print-options.js`: Print options: the usual defaults picked from what a printer supports.
- `print-submit.js`: Print submit: one job per file, started through the core and tracked on the controller.

<!-- pages:end -->
