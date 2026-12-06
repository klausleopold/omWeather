# omWeather development

Read the Omarchy and omarchy-shell-plugin-development skills. Edit source here,
not the installed copy or packaged shell. Use `python3 install.py` from a clean committed local checkout; it uses the official Git add/update commands and never writes shell.json (including migration/rollback). Legacy IDs require manual migration. Updates
restart the shell, so mention possible RAM-only draft loss first. Preserve the
bar slot and unrelated shell.json settings. No external writes except the
explicit local location/preferences controls. Backend stdout is JSON only.
All UI display sinks must remain PlainText, including city names and shared
Button labels. Tooltips must use only local translations or static text and
PlainText rendering; never pass arbitrary remote or location text. Use model `geosphere_seamless` and preserve
the visible AROME/ECMWF attribution. Missing values are not zero or clear skies.

Use kl-ai-coding-workflow and kl-git-workflow for every change.
Publish only to the authorized repository https://github.com/klausleopold/omWeather.
Release tags and Marketplace submission require separate explicit owner approval.
