/**
 * OrangeHRM for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the console tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/orangehrm/ (with the first feature of a site), and
 * its AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills, the
 * command in AI Commands, the prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in the
 * Build list because it is a cmd-*-project.sh, the row menus are the core's, the AI items are listed like any other.
 * What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. An HR site is a DDEV project of type php: the plugin claims it with .ddev/config.orangehrm.yaml,
 * and the core's tools call its functions under orangehrm.
 */
export const PLATFORM = 'orangehrm';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-orangehrm-project.sh', 'cmd-tools-orangehrm-console.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['orangehrm-site-builder', 'orangehrm-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['orangehrm-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['orangehrm-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['orangehrm-build-and-test', 'orangehrm-scenarios-for-an-area'];

/** What the assistant is told about OrangeHRM in this workspace. */
export function assistantContext(): string {
  return [
    'OrangeHRM (a plugin, @webship.co/workspace-orangehrm): an HR site is built with',
    '`bash cmd-orangehrm-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'the release archive of OrangeHRM Starter (5.9.1 by default, with `--orangehrm-version`) installed with its own command-line installer,',
    'in a DDEV project of type php served by Apache (PHP 8.3, MariaDB, each container capped at 1 GB); the application answers at https://<name>.ddev.site/web/index.php.',
    '`--install` adds the test data of the step pack @webship-js/orangehrm-steps: the leave and timesheet periods, the employees Sam Supervisor, Emma Employee,',
    'Lina Hart, Omar Haddad and Noor Saleh, the leave type Webship Annual (12 days for Emma), the customer Northwind Partners with the project Payroll Revamp and its activity Development,',
    'and the vacancy Junior Developer; `--add-users` makes the accounts supervisor and employee (the ESS role) beside administrator (Admin), with the workspace\'s shared password.',
    'No registration with the vendor.',
    '`bash cmd-tools-orangehrm-console.sh <name>` says what the site is; `--run "<command>"` runs its console (bin/console) in the web container,',
    '`--logs` shows its log, `--counts` says what the site holds, `--tidy` removes what a stopped test run left, `--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the HR step pack; `--run` runs the suite.',
    `For HR site work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the open-source release: never a paid add-on or a sign-in to any service.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
