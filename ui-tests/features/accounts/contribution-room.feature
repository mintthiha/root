@UI @Accounts @ContributionRoom
Feature: Contribution Room

  # The date is fixed because TFSA room grows every January. The CRA's total for 2009 to 2026 is $109,000.
  @Smoke
  Scenario Outline: TFSA room for someone born in <born> who used <elsewhere> elsewhere
    Given the user is on the dashboard
    And the date is "2026-06-15"
    And a "TFSA" account exists for "Abel Roy"
    And the user's profile has these contribution details:
      | Year of Birth            | <born>      |
      | TFSA Room Used Elsewhere | <elsewhere> |
    When the user opens the account for "Abel Roy"
    And the user deposits 4000
    Then the contribution room shows "<remaining> remaining"
    And the contribution room shows "of <lifetime> estimated lifetime room"

    Examples:
      | born | elsewhere | remaining   | lifetime    |
      | 1990 | 0         | $105,000.00 | $109,000.00 |
      | 1990 | 20000     | $85,000.00  | $109,000.00 |
      | 2008 | 0         | $3,000.00   | $7,000.00   |

  Scenario: TFSA room needs a birth year
    Given the user is on the dashboard
    And a "TFSA" account exists for "Bella Roy"
    When the user opens the account for "Bella Roy"
    Then the contribution room shows "Enter your birth year on your profile to estimate your TFSA room"

  Scenario: Every TFSA uses the same room, and moving money between them uses none
    Given the user is on the dashboard
    And the date is "2026-06-15"
    And these accounts exist:
      | type | name      | balance |
      | TFSA | Cora Roy  | 2000    |
      | TFSA | Dylan Roy | 1000    |
    And the user's profile has these contribution details:
      | Year of Birth | 2008 |
    When the user opens the account for "Cora Roy"
    Then the contribution room shows "$4,000.00 remaining"
    When the user transfers 500 to "Dylan Roy"'s account
    And the user reloads the page
    Then the available balance shows "$1,500.00"
    And the contribution room shows "$4,000.00 remaining"

  @Smoke
  Scenario: RRSP room comes from the deduction limit
    Given the user is on the dashboard
    And a "RRSP" account exists for "Edith Roy"
    When the user opens the account for "Edith Roy"
    Then the contribution room shows "Enter your RRSP deduction limit from your CRA Notice of Assessment"
    Given the user's profile has these contribution details:
      | RRSP Deduction Limit | 10000 |
    When the user opens the account for "Edith Roy"
    And the user deposits 4000
    Then the contribution room shows "$4,000.00 of $10,000.00 used (40%)"

  @Smoke
  Scenario: FHSA room is counted for this year and for life
    Given the user is on the dashboard
    And a "FHSA" account exists for "Felix Roy"
    And "Felix Roy" contributed 8000 last year
    When the user opens the account for "Felix Roy"
    And the user deposits 3000
    Then the contribution room shows "$3,000.00 of $8,000.00"
    And the contribution room shows "$11,000.00 of $40,000.00"

  @Smoke
  Scenario Outline: A deposit of <amount> to a new <type> warns about the limit
    Given the user is on the dashboard
    And the date is "2026-06-15"
    And a "<type>" account exists for "Greta Roy"
    And the user's profile has these contribution details:
      | Year of Birth        | 2008  |
      | RRSP Deduction Limit | 10000 |
    When the user opens the account for "Greta Roy"
    And the user types a deposit of <amount>
    Then the contribution warning says "<warning>"

    Examples:
      | type | amount | warning                                                                               |
      | TFSA | 6500   | This contribution would leave only $500.00 of your estimated TFSA room.               |
      | TFSA | 7500   | This contribution may put you $500.00 over your estimated TFSA room.                  |
      | RRSP | 9500   | This contribution would leave only $500.00 of your estimated RRSP room.               |
      | RRSP | 10500  | This contribution may put you $500.00 over your estimated RRSP deduction limit.       |
      | FHSA | 7500   | This contribution would leave only $500.00 of your $8,000 FHSA annual limit for 2026. |
      | FHSA | 8500   | This contribution may exceed your $8,000 FHSA annual limit for 2026.                  |

  Scenario: A deposit well within the room has no warning
    Given the user is on the dashboard
    And the date is "2026-06-15"
    And a "TFSA" account exists for "Hugo Roy"
    And the user's profile has these contribution details:
      | Year of Birth | 2008 |
    When the user opens the account for "Hugo Roy"
    And the user types a deposit of 7500
    Then the contribution warning says "This contribution may put you $500.00 over your estimated TFSA room."
    When the user types a deposit of 5000
    Then there is no contribution warning

  Scenario: The FHSA lifetime limit counts contributions from past years
    Given the user is on the dashboard
    And a "FHSA" account exists for "Iris Roy"
    And "Iris Roy" contributed 38000 last year
    When the user opens the account for "Iris Roy"
    And the user types a deposit of 3000
    Then the contribution warning says "This contribution may exceed your $40,000 FHSA lifetime limit."

  Scenario: Bloom allows a deposit over the limit, and says so
    Given the user is on the dashboard
    And the date is "2026-06-15"
    And a "TFSA" account exists for "Jonas Roy"
    And the user's profile has these contribution details:
      | Year of Birth | 2008 |
    When the user opens the account for "Jonas Roy"
    And the user deposits 7500
    Then the toast starts with "Heads up: you may now be over your estimated TFSA room."
    And the available balance shows "$7,500.00"
    And the contribution room shows "$0.00 remaining"
    And the contribution room shows "You may be over your estimated TFSA room."

  # Bloom bug: a withdrawal frees its room at once. The CRA gives TFSA room back the next January, as
  # Bloom's own Learn card says, and never gives RRSP or FHSA room back.
  @Pending
  Scenario Outline: A withdrawal from a <type> does not give its room back this year
    Given the user is on the dashboard
    And the date is "2026-06-15"
    And a "<type>" account exists for "Kara Roy"
    And the user's profile has these contribution details:
      | Year of Birth        | 2008  |
      | RRSP Deduction Limit | 10000 |
    When the user opens the account for "Kara Roy"
    And the user deposits 5000
    And the user withdraws 5000
    And the user reloads the page
    Then the available balance shows "$0.00"
    And the contribution room shows "<room>"

    Examples:
      | type | room                               |
      | TFSA | $2,000.00 remaining                |
      | RRSP | $5,000.00 of $10,000.00 used (50%) |
      | FHSA | $5,000.00 of $40,000.00            |
