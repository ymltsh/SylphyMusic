# Minimal plugin project

Copy this directory, choose your own unique reverse-domain plugin ID, and edit manifest.json and main.js. The declaration file in the parent directory provides editor completion; copy it into your project and update the reference path if needed.

From the SylphyMusic repository root, run:

    node tool/plugins/pack.mjs examples/plugins/template/manifest.json examples/plugins/template/main.js hello.sylphyplugin

Install locally, or host the resulting package and optionally generate catalog.json using tool/plugins/catalog.mjs. Tools refuse to overwrite output files; choose a new output path or remove obsolete generated output yourself. No official repository registration is required. The plugin is disabled until explicitly enabled. See docs/PLUGIN_DISTRIBUTION.md and docs/PLUGIN_EXTENSIONS.md for the experimental API.
