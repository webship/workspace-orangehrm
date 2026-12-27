# @webship.co/workspace-orangehrm

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-orangehrm) · [GitHub](https://github.com/webship/workspace-orangehrm) · [Issues](https://github.com/webship/workspace-orangehrm/issues) · [Releases](https://github.com/webship/workspace-orangehrm/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

<p align="center"><img src="https://raw.githubusercontent.com/webship/orangehrm-steps/2.0.x/assets/logo.png" alt="OrangeHRM logo" width="120"></p>

OrangeHRM for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
HR site of OrangeHRM Starter, in containers (the release archive installed with the system's own command-line
installer, and the test data of the step pack: made-up employees, a leave type with a balance, a customer with a
project, a vacancy), a tool that runs the system's console in the site's container, the default accounts, the
[HR step pack](https://github.com/webship/orangehrm-steps) wired into the workspace's testing setup, and its AI items
(two agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): an HR site is a row like any other, so the row menus the core draws
(start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its sites with a file of its own
(`.ddev/config.orangehrm.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its site the way the
workspace's other PHP plugins do: the system's code in the web container.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-orangehrm --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate orangehrm --with-needs                        # plugins.orangehrm in settings.yml
bash core/scripts/plugins.sh --install orangehrm                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure orangehrm                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require orangehrm --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove orangehrm` then takes the package out of the
dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-orangehrm-project.sh`, `cmd-tools-orangehrm-console.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `orangehrm-site-builder`, `orangehrm-tester` | `ai-agents/` |
| The skill `orangehrm-scenarios` | `ai-skills/` |
| The command `/orangehrm-test` | `ai-commands/` |
| The prompts `orangehrm-build-and-test`, `orangehrm-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate orangehrm --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install orangehrm
```

Everything the builder runs for a site runs in containers, through the container tool the workspace already needs:
the download of the release archive, PHP, npm (which fetches the test data tool from the step pack's package) and the
database are the containers'. The plugin asks for no command of its own on the machine. Its sites run on DDEV, the
workspace's default runtime; the builder does not offer the other runtimes of the workspace yet.

A site is light: a web and a database container, each capped at 1 GB, about 350 MB of memory in use, on the images the
workspace's PHP projects share; the installed site is about 300 MB.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-orangehrm-project.sh` | The builder, in the Build list as **OrangeHRM (an HR system, with the test data)**, installed into every sites folder |
| `commands/cmd-tools-orangehrm-console.sh` | The console and the run of a site: what the site is, a console command, its log, what it holds, a tidy-up, the default accounts |
| `scripts/functions/fun-orangehrm.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_orangehrm_users`, `add_orangehrm_users`, `cancel_orangehrm_users`, `testing_configure_orangehrm`) |
| `scripts/args/arg-orangehrm.sh`, `arg-orangehrm-console.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `ai/agents/orangehrm-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/orangehrm-tester.md` | The agent that writes and runs scenarios with the HR step pack |
| `ai/skills/orangehrm-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/orangehrm-test.md` | The slash command `/orangehrm-test <site>`: set up, match every step, run, report |
| `ai/prompts/orangehrm-build-and-test.md`, `orangehrm-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about OrangeHRM here |
| `features/orangehrm.feature` | Scenarios for the dashboard's own browser suite |

The test data tool itself (`site/tools/webship-test-setup.php` of `@webship-js/orangehrm-steps`) is not copied here: the
builder takes it from the step pack's package at the release line it pins (`^2.0.0`), so the site the workspace builds
is the one the pack's CI proves. `ORANGEHRM_STEPS_SOURCE=<a package tarball or a checkout of the pack>` takes it from there
instead.

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from the reference

OrangeHRM is a PHP application shipped as a release archive with its own installer. The plugin keeps the shape of the
reference and changes only this:

| | WordPress (the reference) | OrangeHRM |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=php --docroot=""` (the release folder is the web root; the application answers at `/web/index.php`), PHP 8.3, MariaDB, Apache |
| Recognised by | The DDEV project type | The file `.ddev/config.orangehrm.yaml` (the type php is not the system's own): the release, whether the test data is in, and the plugin's claim on the project |
| Getting the code | `wp core download` | The release archive from the system's GitHub releases, fetched and unpacked in the web container |
| Install | `wp core install` | `--install`: the system's own command-line installer (`php installer/cli_install.php`, its answers in a file only its owner reads, removed after; no registration with the vendor), then the test data of the step pack through the site's own REST API (periods, employees, accounts, leave type and balances, project, vacancy) |
| Accounts | WP-CLI | The step pack's test data tool (`php webship-test-setup.php users`) in the web container, the password in a file only its owner reads (never on a command line) |
| Removing it | `ddev delete` | The same |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`orangehrm`) |

No public domain and no account anywhere: the site answers at `https://<name>.ddev.site/web/index.php` through the
container tool's router. OrangeHRM is under the GPL-3.0 licence.

## Users and roles

The accounts the plugin makes, the ones a scenario signs in as.

| User | Role | What they can do |
| --- | --- | --- |
| `administrator` | Admin (employee Ada Lovegood) | Everything |
| `supervisor` | ESS (employee Sam Supervisor) | Their own records, and the leave and timesheets of the employees they supervise |
| `employee` | ESS (employee Emma Employee, supervised by Sam) | Their own records, leave and timesheets, the directory |

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-orangehrm-project.sh orangehrmsite --install --add-users                              # the release 5.9.1
bash cmd-orangehrm-project.sh orangehrmsite --orangehrm-version 5.9.1 --install --add-users    # a release of its GitHub releases
bash cmd-orangehrm-project.sh orangehrmbare                                                    # the release as it comes
```

| Flag | What it does |
| --- | --- |
| `--install` | The system's own command-line installer and the test data of the step pack: the leave and timesheet periods, the employees Sam Supervisor, Emma Employee, Lina Hart, Omar Haddad and Noor Saleh, the leave type Webship Annual with 12 days for Emma in this and the next leave period, every day a working day, the customer Northwind Partners with the project Payroll Revamp and its activity Development, the vacancy Junior Developer. Without it the release as it comes, its web installer waiting |
| `--add-users` | With `--install`: the accounts supervisor and employee (without it only administrator signs in) |
| `--orangehrm-version <5.X.Y>` | The release, `5.9.1` (the one the step pack is proven on) by default |
| `--launch` | Open the sign-in page when the site is ready |

The site answers at `https://orangehrmsite.ddev.site/web/index.php`. A project of the same name is deleted first, with
its database. A build takes about three minutes (the download, then the installer).

`ddev config`, `ddev start` and the delete before a build run one at a time on the machine: the builder and its tool
hold the lock the dashboard and the core's ddev wrapper hold (`.ddev-router.lock` in the workspace folder;
`WORKSPACE_DDEV_LOCK` names another file), so two builds never recreate DDEV's router at once. `lock_wait` in
`core/config/plugin.orangehrm.settings.yml` (optional) is how many seconds it waits for the lock, 1800 by default.

### Work on a site

```bash
bash cmd-tools-orangehrm-console.sh orangehrmsite                                  # release, address, accounts
bash cmd-tools-orangehrm-console.sh orangehrmsite --run "list"                     # a console command in the web container
bash cmd-tools-orangehrm-console.sh orangehrmsite --run "cache:clear"
bash cmd-tools-orangehrm-console.sh orangehrmsite --logs                           # the end of the site's own log
bash cmd-tools-orangehrm-console.sh orangehrmsite --counts                         # the accounts, employees, leave, hours … it holds
bash cmd-tools-orangehrm-console.sh orangehrmsite --tidy                           # remove what a stopped test run left ("Webship Test …")
bash cmd-tools-orangehrm-console.sh orangehrmsite --add-users                      # the default accounts again
bash cmd-tools-orangehrm-console.sh orangehrmsite --cancel-users                   # remove supervisor and employee (administrator stays)
```

### The default accounts

| Account | Employee | Role | Handle in the tests |
| --- | --- | --- | --- |
| `administrator` | Ada Lovegood | Admin | `administrator` |
| `supervisor` | Sam Supervisor | ESS | `supervisor` |
| `employee` | Emma Employee | ESS | `employee` |

Each account has the password of the workspace's other default lists and signs in with its username. They are written
by the step pack's test data tool, run in the web container and signed in as the administrator; the password goes in a
file only its owner reads, which is deleted right after (never on a command line). **Cancel** removes supervisor and
employee (their employees stay, and administrator, the installer's first account, stays). They are for local sites and
for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for a site this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh orangehrmsite orangehrm       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh orangehrmsite orangehrm
```

A site built without `--install` has not the test data: the tools say so and change nothing.

### Test a site

```bash
bash cmd-tools-testing.sh orangehrmsite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh orangehrmsite --run            # run the suite in the container
bash cmd-tools-testing.sh orangehrmsite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For an HR site it also adds `@webship-js/orangehrm-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the browser messages the
site's error statuses cause (400, 401, 403, 404, 422), the users registry (the handles above, overridable with
`WEBSHIP_USER_<HANDLE>_USERNAME` and `_PASSWORD`), the tags that keep the pack's assertions that must fail out of a normal run, and
the site's address in place of the starter's `http://localhost:8080`. It places `tests/features/site.feature` when the
project has none, and makes sure the default accounts are in a site with the test data. Run it again and it adds what
is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `orangehrm-scenarios` lists them by
area):

```gherkin
Feature: Leave
  Scenario: The employee sees the leave balance
    Given I log in as "employee"
    When I open the menu "Leave" > "Apply"
    And I choose "Webship Annual" in the "Leave Type" field
    Then the leave balance should be "12.00 Day(s)"
```

`tests/features/site.feature` and the features of the step pack pass on a site built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places it in
the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `orangehrm-site-builder` | Build, maintain or remove a site with the commands above, in containers only |
| Agent | `orangehrm-tester` | Set the testing stack up, look at the pages in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `orangehrm-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real site, and three features that pass on a site with the test data and the default accounts |
| Command | `/orangehrm-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `orangehrm-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `orangehrm-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a site |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command into
Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh orangehrm-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh orangehrm-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh orangehrm-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's **New
screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from the folder
it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout are
Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says in words
what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/orangehrm.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.

---

Logo: the system's own mark, `web/images/ohrm_logo.png` of the OrangeHRM 5.9.1 release (GPL-3.0), from the step pack's
repository.
