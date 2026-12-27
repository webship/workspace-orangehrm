#!/usr/bin/env bash

# OrangeHRM for the Webship Workspace: build an HR site of the open-source system from its release archive, installed
# with its own command-line installer, with the test data of the step pack (made-up employees, a leave type with a
# balance, a customer with a project, a vacancy), run its console in its container, and wire its step pack into the
# testing setup.
#
# Placed by `plugins.sh --install orangehrm` in core/scripts/plugins/orangehrm/functions/, where bootstrap sources it
# after the core's own functions. Everything runs in containers (DDEV by default: `ddev exec php bin/console …`), never
# on the host. Only the open-source release: no paid add-on, no registration with the vendor, no sign-in to any service.
#
# A site is a project of the DDEV type php (Apache, PHP 8.3, MariaDB) whose web root is the release folder: the
# application answers at /web/index.php. That type is not the system's own: the plugin claims the project with a file of
# its own (.ddev/config.orangehrm.yaml, written by the builder: the release and whether the test data is in), and four
# names are the ones the core's tools look for:
#   set_orangehrm_users          the default accounts                     (cmd-tools-add-users.sh <project> orangehrm)
#   add_orangehrm_users          make them in the site                    (the same tool, and --add-users of the builder)
#   cancel_orangehrm_users       remove them again                        (cmd-tools-cancel-users.sh <project> orangehrm)
#   testing_configure_orangehrm  the step pack in the testing stack       (cmd-tools-testing.sh <project>)

# The step pack an HR site is tested with, and the release line it is required at. The test data tool the builder uses
# ships in that package (its site/ folder): the builder takes it from the release line below, or from the package
# tarball or folder ORANGEHRM_STEPS_SOURCE names.
readonly ORANGEHRM_STEPS_PACKAGE='@webship-js/orangehrm-steps';
readonly ORANGEHRM_STEPS_VERSION='^2.0.0';

# The release the builder installs when none is asked for, the one the step pack is proven on.
readonly ORANGEHRM_DEFAULT_VERSION='5.9.1';

# The default accounts, the ones a scenario signs in as: administrator (the Admin role, the installer's first account,
# employee Ada Lovegood), supervisor (the ESS role, employee Sam Supervisor, the supervisor of Emma Employee), employee
# (the ESS role, employee Emma Employee, 12 days of the leave type "Webship Annual"). Accounts are configuration: a test
# suite never creates or deletes one. The system signs in with the username.
function set_orangehrm_users() {
  users=(administrator supervisor employee);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='Admin';
  user_supervisor_role='ESS';
  user_employee_role='ESS';
  user_administrator_employee='Ada Lovegood';
  user_supervisor_employee='Sam Supervisor';
  user_employee_employee='Emma Employee';
}

# Is this folder a site of this plugin? The builder leaves .ddev/config.orangehrm.yaml in it.
function orangehrm_is_project() {
  [ -f "$1/.ddev/config.orangehrm.yaml" ] ;
}

# Go to the project a tool was asked about, or say why not.
function orangehrm_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! orangehrm_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not an HR site of this plugin (it has no .ddev/config.orangehrm.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# Was the site installed with the test data of the step pack (built with --install)?
function orangehrm_is_installed() {
  grep -q '^  - ORANGEHRM_TEST_DATA=true$' "${1:-.}/.ddev/config.orangehrm.yaml" 2>/dev/null ;
}

# The plugin's claim on the project, and what the web container is told: the release and whether the test data is in.
# Also a memory cap for the web and database containers.
function orangehrm_write_ddev_config() {
  local project_path="$1" version="$2" install="$3" ;
  cat > "${project_path}/.ddev/config.orangehrm.yaml" <<YAMLEOF
# The claim of the workspace's OrangeHRM plugin on this project (an HR site from its release archive). Written by the
# builder of the workspace; build again rather than editing by hand.
web_environment:
  - ORANGEHRM_VERSION=${version}
  - ORANGEHRM_TEST_DATA=${install}
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.orangehrm-memory.yaml" <<YAMLEOF
# The memory cap of the containers of this HR site (written by the builder of the workspace).
services:
  web:
    mem_limit: 1g
  db:
    mem_limit: 1g
YAMLEOF
}

# The test data tool of the step pack (site/tools/webship-test-setup.php), into the root of the site: from the tarball
# or folder ORANGEHRM_STEPS_SOURCE names, else from npm at the release line of this plugin (npm runs in the web
# container).
function orangehrm_fetch_test_tool() {
  local project_path="$1" ;
  local target="${project_path}/webship-test-setup.php" ;
  if [ -n "${ORANGEHRM_STEPS_SOURCE:-}" ] && [ -d "${ORANGEHRM_STEPS_SOURCE}/site" ] ; then
    cp "${ORANGEHRM_STEPS_SOURCE}/site/tools/webship-test-setup.php" "${target}" || return 1 ;
  elif [ -n "${ORANGEHRM_STEPS_SOURCE:-}" ] && [ -f "${ORANGEHRM_STEPS_SOURCE}" ] ; then
    tar -xzf "${ORANGEHRM_STEPS_SOURCE}" -O package/site/tools/webship-test-setup.php > "${target}" || return 1 ;
  else
    ddev exec "cd /tmp && rm -rf webship-js-orangehrm-steps-*.tgz && npm pack --silent '${ORANGEHRM_STEPS_PACKAGE}@${ORANGEHRM_STEPS_VERSION}' > /dev/null && tar -xzf webship-js-orangehrm-steps-*.tgz -O package/site/tools/webship-test-setup.php > /var/www/html/webship-test-setup.php && rm -f webship-js-orangehrm-steps-*.tgz" < /dev/null || return 1 ;
  fi
  [ -s "${target}" ] || { echo "The test data tool of ${ORANGEHRM_STEPS_PACKAGE} was not found." ; return 1 ; } ;
}

# Run the test data tool (setup, users, cancel, counts, tidy) in the web container. It signs in to the site as the
# administrator; the password goes in a file only its owner reads, which the tool reads and this function deletes:
# never on a command line.
function orangehrm_test_tool() {
  local action="$1" password="${2:-}" ;
  if [ ! -s webship-test-setup.php ] ; then
    orangehrm_fetch_test_tool "$(pwd)" || return 1 ;
  fi
  if [ -z "${password}" ] ; then
    ddev exec "php webship-test-setup.php ${action}" < /dev/null ;
    return $? ;
  fi
  ( umask 077 ; printf '%s\n' "${password}" > .webship-test-password ) || return 1 ;
  ddev exec "WEBSHIP_TEST_PASSWORD_FILE=.webship-test-password php webship-test-setup.php ${action}" < /dev/null ;
  local status=$? ;
  rm -f .webship-test-password ;
  return ${status} ;
}

# The release archive, downloaded and unpacked in the web container into the project folder (its web root).
function orangehrm_fetch_release() {
  local version="$1" ;
  ddev exec "set -e; rm -rf /tmp/orangehrm-release && mkdir -p /tmp/orangehrm-release && cd /tmp/orangehrm-release \
    && curl -fsSL --retry 5 --retry-delay 5 --retry-all-errors -o release.zip 'https://github.com/orangehrm/orangehrm/releases/download/v${version}/orangehrm-${version}.zip' \
    && unzip -q release.zip && cp -a 'orangehrm-${version}/.' /var/www/html/ && cd / && rm -rf /tmp/orangehrm-release" < /dev/null ;
}

# The system's own command-line installer. It reads its answers from installer/cli_install_config.yaml and removes the
# file when it is done; the file holds the administrator's password, so only its owner reads it, and it is removed here
# too whatever happens.
function orangehrm_run_installer() {
  local base_url="$1" password="$2" ;
  local config="installer/cli_install_config.yaml" status=0 ;
  ( umask 077 ; cat > "${config}" <<YAMLEOF
database:
  hostName: db
  hostPort: 3306
  databaseName: db
  privilegedDatabaseUser: db
  privilegedDatabasePassword: db
  useSameDbUserForOrangeHRM: y
  orangehrmDatabaseUser: ~
  orangehrmDatabasePassword: ~
  isExistingDatabase: y
  enableDataEncryption: n
organization:
  name: Webship People
  country: US
instance:
  baseUrl: ${base_url}/web/index.php
admin:
  adminUserName: administrator
  adminPassword: '${password}'
  adminEmployeeFirstName: Ada
  adminEmployeeLastName: Lovegood
  workEmail: administrator@example.com
  contactNumber: ~
  registrationConsent: false
license:
  agree: y
YAMLEOF
  ) || return 1 ;
  ddev exec "php installer/cli_install.php" < /dev/null > /dev/null || status=1 ;
  rm -f "${config}" ;
  ddev exec "test -f lib/confs/Conf.php" < /dev/null || status=1 ;
  return ${status} ;
}

# The release the site runs.
function orangehrm_versions() {
  local version ;
  version="$(sed -n 's/^  - ORANGEHRM_VERSION=//p' .ddev/config.orangehrm.yaml)" ;
  echo "OrangeHRM ${version:-(unknown)}" ;
}

# Build a site from nothing: the project and the release; with --install the system's own installer and the test data
# of the step pack, with --add-users the default accounts.
function orangehrm_build() {
  trim_project_name ;
  local base_url="https://${PROJECT_NAME}.ddev.site" ;
  local version="${ORANGEHRM_VERSION:-${ORANGEHRM_DEFAULT_VERSION}}" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  local install='false' ;

  if ! [[ "${version}" =~ ^5\.[0-9]+(\.[0-9]+)?$ ]] ; then
    echo "--orangehrm-version takes a release such as ${ORANGEHRM_DEFAULT_VERSION} (the default), not ${version}. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the default accounts belong to the employees of the test data." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its containers take it). Nothing was changed." ;
    exit 1 ;
  fi
  [ "${INSTALL}" == 'yes' ] && install='true' ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers and volumes.
  orangehrm_ddev_locked drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  # The release folder is the web root: the application answers at /web/index.php.
  orangehrm_ddev_locked ddev config --project-type=php --docroot="" --project-name=${PROJECT_NAME} --php-version=8.3 \
    --webserver-type=apache-fpm --timezone=UTC --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  orangehrm_write_ddev_config "${project_path}" "${version}" "${install}" || exit 1 ;
  orangehrm_ddev_locked ddev_up start -y < /dev/null || exit 1 ;

  echo "The release ${version}, from its release archive." ;
  orangehrm_fetch_release "${version}" || { echo "The release ${version} could not be fetched." ; exit 1 ; } ;

  if [ "${INSTALL}" == 'yes' ] ; then
    set_orangehrm_users ;
    echo "The system's own installer." ;
    orangehrm_run_installer "${base_url}" "${user_administrator_password}" || { echo "The installation failed." ; exit 1 ; } ;
    orangehrm_fetch_test_tool "${project_path}" || { echo "The test data tool could not be fetched from ${ORANGEHRM_STEPS_PACKAGE}." ; exit 1 ; } ;
    echo "The test data: the periods, the employees, the accounts, the leave type and balances, the project, the vacancy." ;
    orangehrm_test_tool setup "${user_administrator_password}" || { echo "The test data could not be made." ; exit 1 ; } ;
    if [ "${ADD_USERS}" != 'yes' ] ; then
      orangehrm_test_tool cancel "${user_administrator_password}" > /dev/null ;
    fi
  fi

  echo "${doc_name} ${PROJECT_NAME} has been built: $(orangehrm_versions), at ${base_url}/web/index.php." ;
  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" == 'yes' ] ; then
    echo "Sign in at ${base_url}/web/index.php/auth/login. The default accounts: administrator, supervisor, employee (the workspace's shared password)." ;
  elif [ "${INSTALL}" == 'yes' ] ; then
    echo "Sign in at ${base_url}/web/index.php/auth/login as administrator; add the other accounts with cmd-tools-orangehrm-console.sh ${PROJECT_NAME} --add-users." ;
  else
    echo "The release as it comes (built without --install): its web installer waits at ${base_url}/installer/index.php." ;
  fi
  users=() ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch "${base_url}/web/index.php/auth/login" ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Make the default accounts in the site (an account that is there gets its password and role back and is enabled
# again). administrator is the installer's: its password is the one the tool signs in with.
function add_orangehrm_users() {
  orangehrm_enter_project || return 1 ;
  if ! orangehrm_is_installed ; then
    echo "${PROJECT_NAME} has not the test data (it was built without --install): build it again with --install." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name user_role user_employee ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_role="user_${user}_role"; user_employee="user_${user}_employee";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "  User password: the workspace's shared password";
    echo "      User role: ${!user_role}";
    echo "       Employee: ${!user_employee}";
    echo " ================================================================= ";
  done
  local status=0 password="user_${users[0]}_password" ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    orangehrm_ddev_locked ddev start -y < /dev/null || status=1 ;
  fi
  orangehrm_test_tool users "${!password}" || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# Remove the default accounts supervisor and employee (their employees stay; administrator stays: it is the site's
# own).
function cancel_orangehrm_users() {
  orangehrm_enter_project || return 1 ;
  if ! orangehrm_is_installed ; then
    echo "${PROJECT_NAME} has not the test data (it was built without --install)." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo " ================================================================= ";
  done
  local status=0 password="user_${users[0]}_password" ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    orangehrm_ddev_locked ddev start -y < /dev/null || status=1 ;
  fi
  orangehrm_test_tool cancel "${!password}" || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# What cmd-tools-orangehrm-console.sh does: the first of --run, --logs, --counts, --tidy, --add-users, --cancel-users
# that was asked for; with none of them, what the site is.
function orangehrm_console_tool() {
  trim_project_name ;
  orangehrm_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    orangehrm_ddev_locked ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${RUN}" == '_none_' ] ; then
    if ! [[ "${RUN}" =~ ^[a-z][A-Za-z0-9:_-]*( .*)?$ ]] ; then
      echo "--run takes a console command and its arguments (list, cache:clear, orangehrm:run-schedule …), not ${RUN}." ;
      exit 1 ;
    fi
    ddev exec "php bin/console ${RUN}" < /dev/null ;
    exit $? ;
  fi

  set_orangehrm_users ;
  if [ "${LOGS}" == 'yes' ] ; then
    ddev exec "tail -n 200 src/log/orangehrm.log 2>/dev/null || echo 'The site has written no log yet.'" < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] || [ "${TIDY}" == 'yes' ] ; then
    if ! orangehrm_is_installed ; then
      echo "${PROJECT_NAME} has not the test data (it was built without --install)." ;
    elif [ "${TIDY}" == 'yes' ] ; then
      orangehrm_test_tool tidy "${user_administrator_password}" ;
    else
      orangehrm_test_tool counts ;
    fi
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    add_orangehrm_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    cancel_orangehrm_users ;
  else
    echo "${doc_name}/${PROJECT_NAME}: $(orangehrm_versions)" ;
    echo "  the site:            https://${PROJECT_NAME}.ddev.site/web/index.php/auth/login" ;
    if orangehrm_is_installed ; then
      echo "  the test data:       the made-up employees, leave type, project and vacancy (the accounts: administrator, supervisor, employee, the workspace's shared password)" ;
    else
      echo "  the release as it comes (built without --install): its web installer, no accounts" ;
    fi
  fi
  users=() ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of an HR site. The core's testing_configure calls this in the project folder
# once webship-js is scaffolded and before the dependencies are installed; for a project that is not one of this
# plugin's it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives cucumber.js
# the tags that keep the pack's assertions that must fail out of a normal run, the browser messages the site's error
# statuses cause and the users registry of the default accounts (a handle a scenario reads, mapped to an account), and
# writes a first feature when the project has none of its own. Every part is skipped when it is already there, so a
# second run adds what the first missed and never resets a suite.
function testing_configure_orangehrm() {
  local project_path="$1";
  orangehrm_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  OrangeHRM: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the HR step pack (${ORANGEHRM_STEPS_PACKAGE} ${ORANGEHRM_STEPS_VERSION}).";
  set_orangehrm_users ;
  local registry="" user user_password user_employee ;
  for user in "${users[@]}" ; do
    user_password="user_${user}_password"; user_employee="user_${user}_employee";
    registry="${registry}${user}|${!user_password}|${!user_employee}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${ORANGEHRM_STEPS_PACKAGE}" "${ORANGEHRM_STEPS_VERSION}" 'WEBSHIP_USER' "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry, address = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*javascript:", src, re.M):
    additions += [
        pad + "// Left out: the browser logs \"Failed to load resource ... status of N\" for a page that answers with an error",
        pad + "// status: the sign-in the site refuses (401), a page a role may not open (403), a form the site refuses (400, 422).",
        pad + "javascript: { mode: process.env.WEBSHIP_JS_ERROR_MODE || 'warn', levels: ['error'], ignore: 'status of (400|401|403|404|422)', beforeScenario: false, afterScenario: true },",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of the site (the default accounts:",
        pad + "// cmd-tools-orangehrm-console.sh --add-users). The username is the handle; %s_<HANDLE>_USERNAME and" % prefix,
        pad + "// _PASSWORD replace them. name is the employee of the account, as the user menu shows it.",
        pad + "users: {",
    ]
    for handle, password, name in rows:
        additions.append(pad + "  %s: { password: '%s', name: '%s' }," % (handle, password, name))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the site's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the site (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the site yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/orangehrm/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the sign-in, the menus of each role and the employee list" ;
  fi

  # The scenarios sign in as the default accounts: make sure a site with the test data has them.
  if orangehrm_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && orangehrm_test_tool users "${user_administrator_password}" > /dev/null 2>&1 ) ; then
      echo "  the default accounts are in the site (${users[*]})" ;
    else
      echo "  The default accounts could not be made: is the site running (ddev start in ${project_path})?" ;
    fi
  else
    echo "  ${PROJECT_NAME:-the site} has not the test data (built without --install): tests/features/site.feature needs it." ;
  fi
}

# One ddev config, start, restart or delete at a time on this machine: each one can recreate DDEV's shared router,
# and two at once can leave it removed, taking every *.ddev.site address down. The lock is the one the dashboard and
# the core's ddev wrapper hold (WORKSPACE_DDEV_LOCK names another file); a caller that holds it already says so with
# DDEV_ROUTER_LOCK_HELD, and then it is not taken again. The wait for it is plugin_orangehrm_lock_wait seconds
# (core/config/plugin.orangehrm.settings.yml, 1800 by default). With no flock on the machine the command runs as before.
function orangehrm_ddev_locked() {
  local lock="${WORKSPACE_DDEV_LOCK:-${WORKSPACE_ROOT}/.ddev-router.lock}" wait="${plugin_orangehrm_lock_wait:-1800}" fd rc ;
  [[ "${wait}" =~ ^[0-9]+$ ]] || wait=1800 ;
  if [ -n "${DDEV_ROUTER_LOCK_HELD:-}" ] || ! command -v flock > /dev/null 2>&1 || ! { exec {fd}>> "${lock}" ; } 2> /dev/null ; then
    "$@" ;
    return $? ;
  fi
  if ! flock -x -n "${fd}" ; then
    echo "Waiting for another ddev config or start on this machine to finish (${lock})." ;
    if ! flock -x -w "${wait}" "${fd}" ; then
      exec {fd}>&- ;
      echo "The ddev lock ${lock} was not free after ${wait} s." ;
      return 1 ;
    fi
  fi
  ( exec {fd}>&- ; export DDEV_ROUTER_LOCK_HELD=1 ; "$@" ) ;
  rc=$? ;
  exec {fd}>&- ;
  return ${rc} ;
}
