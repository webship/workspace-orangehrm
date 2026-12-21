#!/usr/bin/env bash

# Installed by the OrangeHRM plugin (plugins.sh --install orangehrm); __WORKSPACE__ is the workspace it was installed
# into.
#
# The console and the run of one HR site of this workspace, in its containers: say what the site is, run a console
# command, show its log, say what the site holds, remove what a stopped test run left, add or cancel the default
# accounts. Nothing here runs on the host.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="orangehrm";

ARGPARSE_DESCRIPTION="Run the console of an HR site of __WORKSPACE__: status, a command, its log, what it holds, a tidy-up, the default accounts"
# The args file comes with the plugin: core/scripts/plugins/orangehrm/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/orangehrm/args/arg-orangehrm-console.sh || exit 1 ;

shift $#;

orangehrm_console_tool ;
