#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The HR site in this workspace.')
parser.add_argument('-r', '--run',
                    default="_none_",
                    help='A console command and its arguments, run in the web container (list, cache:clear, orangehrm:run-schedule ...). Example: --run "list"')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the site\'s own log.')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the site holds (the accounts, employees, leave, timesheet hours, candidates, vacancies ...), to compare test runs.')
parser.add_argument('--tidy',
                    action='store_true',
                    default=False,
                    help='Remove what a stopped test run left behind: employees and candidates named "Webship Test ...", the open leave and the timesheets of the employee account.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default accounts supervisor and employee again (their passwords and role back, enabled).')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Remove the default accounts supervisor and employee (their employees stay; administrator stays: it is the site\'s own).')
ARGEOF
