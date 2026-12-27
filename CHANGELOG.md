# Changelog

## 1.0.1 (2026-12-27)

- #3 Take the host network lock around `ddev config` and `ddev start`: the builder and its tool hold the lock the
  dashboard and the core's ddev wrapper hold (`WORKSPACE_DDEV_LOCK` names another file), `lock_wait` in
  `core/config/plugin.orangehrm.settings.yml` sets how long it waits for it.

## 1.0.0 (2026-12-21)

- First release: the OrangeHRM builder (`cmd-orangehrm-project.sh`, the release 5.9.1 from its release archive in a
  DDEV project of type php, installed with the system's own command-line installer, with the test data of
  `@webship-js/orangehrm-steps` and the default accounts), the console tool (`cmd-tools-orangehrm-console.sh`), the
  four user functions the core calls, the testing hook that wires the step pack in, and the AI items: the agents
  `orangehrm-site-builder` and `orangehrm-tester`, the skill `orangehrm-scenarios`, the command `/orangehrm-test` and
  two prompts.
