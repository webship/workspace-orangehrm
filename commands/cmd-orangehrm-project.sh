#!/usr/bin/env bash

# workspace-name: OrangeHRM (an HR system, with the test data)

# Installed by the OrangeHRM plugin (plugins.sh --install orangehrm); __WORKSPACE__ is the workspace it was installed
# into.
#
# Build an HR site in containers: the release archive of OrangeHRM Starter, in a project of type php served by Apache
# at https://<name>.ddev.site/web/index.php. With --install its own command-line installer and the test data of the
# step pack (made-up employees, a leave type with a balance, a project and a vacancy); with --add-users its default
# accounts administrator, supervisor and employee.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="orangehrm";
distribution_title="OrangeHRM";
distribution_webroot="";

ARGPARSE_DESCRIPTION="Build an OrangeHRM site in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/orangehrm/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/orangehrm/args/arg-orangehrm.sh || exit 1 ;

shift $#;

orangehrm_build ;
