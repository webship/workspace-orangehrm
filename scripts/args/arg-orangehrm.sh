#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Install the site with the system\'s own command-line installer (the administrator account, no registration with the vendor) and add the test data of the step pack: the leave and timesheet periods, five made-up employees, the leave type Webship Annual with a balance, a customer with a project and an activity, a vacancy. Without it the release as it comes, its web installer waiting.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, make the default accounts supervisor and employee (the ESS role, each the account of a made-up employee, the workspace\'s shared password) beside administrator. What the test scenarios sign in as.')
parser.add_argument('-v', '--orangehrm-version',
                    default="",
                    help='The release, 5.9.1 (the one the step pack is proven on) by default. Example: --orangehrm-version 5.9.1')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the sign-in page in a browser when the site is ready.')
ARGEOF
