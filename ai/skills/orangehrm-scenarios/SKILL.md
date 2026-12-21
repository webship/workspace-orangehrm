---
name: orangehrm-scenarios
description: Write webship-js scenarios for an HR site of OrangeHRM in the Webship Workspace from phrases that exist — the HR step pack's steps by area (the sign-in form and its refusal, the main menu of each role and the menus of a module, forms by their labels with the system's own lists and type-ahead boxes, their errors and notices, lists and their rows, employees and their personal details, the employee list, leave with its balance and approval, timesheets submitted and approved, recruitment, the directory), the handles of the users registry, the traps found on a real site, and three features that pass on a site built with the test data and the default accounts. Use when writing or fixing a scenario for an HR site, choosing a step for a page or a leave or timesheet journey, or turning a manual check of a role into a feature.
---

# orangehrm-scenarios

Scenarios for an HR site built with the OrangeHRM plugin (`bash cmd-orangehrm-project.sh <site> --install
--add-users`, the release with the test data of the step pack) in a container-based workspace (DDEV by default),
tested with webship-js and `@webship-js/orangehrm-steps` once `bash cmd-tools-testing.sh <site>` set the project up.
Every phrase below exists in the pack or in webship-js; a scenario names no platform.

## The accounts

Sign in by a handle of the users registry in `cucumber.js`: `administrator` (Admin, employee Ada Lovegood),
`supervisor` (ESS, employee Sam Supervisor) and `employee` (ESS, employee Emma Employee, supervised by Sam). Never
write a password; never create or delete an account in a suite.

## The session and the menus

```gherkin
Given I log in as "employee"
When I try to log in with the username "employee" and the password "Not-the-password-1"
Then the sign-in should be refused with "Invalid credentials"
Then I should be logged in as "employee"
Then I should not be logged in
When I log out
Then the main menu should offer "Leave"
Then the main menu should not offer "Admin"
When I open the menu "Admin" > "User Management" > "Users"
When I open the menu "Time" > "Timesheets" > "My Timesheets"
Then I should see the page "System Users"
```

## Forms

```gherkin
When I enter "DL-4410" in the "Driver's License Number" field
When I enter "1990-04-12" in the "Date of Birth" field
When I choose "Single" in the "Marital Status" field
When I choose "Emma Employee" in the "Employee Name" field by typing "Emma"
When I check the "Female" option
When I press "Save" in the "Personal Details" section
Then I should see the notice "Successfully Updated"
Then the "Marital Status" field should show "Single"
Then the "Last Name" field should show the error "Required"
When I confirm the deletion
```

## Lists, employees and the directory

```gherkin
When I search the employee list for "Lina Hart"
Then the list should count 1 record
Then the list should have a row with:
  | First (& Middle) Name | Last Name | Job Title         |
  | Lina                  | Hart      | Software Engineer |
When I open the row "Lina"
When I add the employee "Webship Test Nora Quill" with the id "9001"
When I delete the row "Webship Test Nora"
When I search the directory for "Emma Employee"
Then the directory should show "Emma Employee"
```

## Leave and time

```gherkin
When I open the menu "Leave" > "Apply"
And I choose "Webship Annual" in the "Leave Type" field
Then the leave balance should be "12.00 Day(s)"
When I apply for "Webship Annual" leave from "[relative:+7 days#YYYY-MM-DD]" to "[relative:+8 days#YYYY-MM-DD]" with the comment "Webship test leave"
When I press "Approve" in the row "Emma Employee"
When I press "Cancel" in the row "[relative:+7 days#YYYY-MM-DD] to [relative:+8 days#YYYY-MM-DD]"
When I log "8:00" hours on "Mon" for the project "Payroll Revamp" and the activity "Development"
When I log "" hours on "Mon" for the project "Payroll Revamp" and the activity "Development"
Then the timesheet should show "08:00" on "Mon" for "Payroll Revamp"
When I open the timesheet of "Emma Employee"
Then the page should show the status "Submitted"
```

## Traps found on a real site

- The forms fill their fields from the site a moment after the page shows: the steps wait for the value.
- Its lists and type-ahead boxes are not the browser's own: `choose` opens the list or types into the box and picks the
  option the way a person does; `enter` refuses a list.
- Labels sit next to their fields, not tied to them: name a field by its label as the form shows it, or by its
  placeholder ("Type for hints...", "Search").
- Pending leave already counts against the balance; a cancelled request stays in the list as "Cancelled". Search the
  leave lists by the dates of the scenario: their filter starts at the current leave period.
- The timesheet of the week is made when its page is first opened. An approved timesheet goes back to "Submitted" when
  an administrator resets it; clear its hours and reject it to leave the site as it was.
- Name what a scenario makes "Webship Test …": a stopped run otherwise leaves an employee or a candidate that changes
  the counts (`cmd-tools-orangehrm-console.sh <site> --tidy` removes those, the open leave and the timesheets of the
  employee account).

## Examples

Three features that pass on a site built with `--install --add-users`: `examples/session.feature`,
`examples/leave.feature` and `examples/employees.feature`.

Copy them into `tests/features/` of the project and run them:

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/session.feature
```

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For an HR system.** Start with `ch10-authentication-authorization.md` (sign-ins, refusals and what each role may do),
  `ch06-form-testing-recipes.md` (the fields, errors and buttons of a form) and `ch07-waiting-dynamic-content.md`
  (waiting on the site's own signals, never on the clock).
