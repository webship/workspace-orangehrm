Feature: The HR site answers, its accounts sign in, and each role reaches its modules
  As the owner of the HR site
  I want the sign-in, the employee list and each default account with its modules to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The accounts are the default ones (cmd-tools-orangehrm-console.sh --add-users); a scenario signs in by a handle of
  # the users registry in cucumber.js, so no password is written here. It passes on a site built with --install
  # --add-users (the test data of the step pack: the made-up employees, the leave type, the project and the vacancy).

  @critical
  Scenario: An account signs in through the form and out again
    Given I log in as "employee"
    Then I should be logged in as "employee"
    When I log out
    Then I should not be logged in

  @js-off
  Scenario: A wrong password is refused
    When I try to log in with the username "employee" and the password "Not-the-password-1"
    Then the sign-in should be refused with "Invalid credentials"
    And I should not be logged in

  Scenario: The employee list shows the made-up employees
    Given I log in as "administrator"
    When I search the employee list for "Emma Employee"
    Then the list should count 1 record
    And the list should have a row with:
      | First (& Middle) Name | Last Name | Supervisor     |
      | Emma                  | Employee  | Sam Supervisor |

  Scenario Outline: Each default account signs in and reaches the leave module
    Given I log in as "<account>"
    Then I should be logged in as "<account>"
    And the main menu should offer "Leave"

    Examples:
      | account       |
      | administrator |
      | supervisor    |
      | employee      |

  Scenario: Only the administrator gets the administration
    Given I log in as "administrator"
    Then the main menu should offer "Admin"
    Given I log in as "employee"
    Then the main menu should not offer "Admin"

  Scenario: The employee sees the leave balance
    Given I log in as "employee"
    When I open the menu "Leave" > "Apply"
    And I choose "Webship Annual" in the "Leave Type" field
    Then the leave balance should be "12.00 Day(s)"
