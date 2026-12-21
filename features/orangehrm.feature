Feature: The OrangeHRM plugin on the dashboard
  Once the plugin is activated and installed, the sites folders offer the HR builder, each
  AI folder lists the items of its kind the plugin ships, and the Plugins page lists the plugin
  with its steps.

  # Settings lists every plugin that was added; the package and what the plugin ships are on its own page.
  Scenario: Settings lists the plugin, and its own page names its package and what it ships
    Given I am on "/settings"
     Then I should see "OrangeHRM"
     When I go to "/settings/plugin/orangehrm"
     Then I should see "@webship.co/workspace-orangehrm"
      And I should see "cmd-orangehrm-project.sh"
      And I should see "orangehrm-site-builder"

  Scenario: A sites folder offers the HR builder
    Given I am on "/dev"
     Then "option[value='cmd-orangehrm-project.sh']" should be attached

  # The AI folders are searched by name: with every plugin on, a folder lists more than one page of items.
  Scenario: The AI Agents folder lists the agents the plugin ships
    Given I am on "/ai-agents?q=orangehrm-"
     Then I should see "orangehrm-site-builder"
      And I should see "orangehrm-tester"

  Scenario: The AI Skills folder lists the skill the plugin ships
    Given I am on "/ai-skills?q=orangehrm-scenarios"
     Then I should see "orangehrm-scenarios"

  Scenario: The AI Commands folder lists the command the plugin ships
    Given I am on "/ai-commands?q=orangehrm-test"
     Then I should see "orangehrm-test"

  Scenario: The AI Prompts folder lists the prompts the plugin ships
    Given I am on "/ai-prompts?q=orangehrm-"
     Then I should see "orangehrm-build-and-test"
      And I should see "orangehrm-scenarios-for-an-area"
