@Bloom @Subscriptions
Feature: Subscriptions

  @Smoke
  Scenario: Summary is empty with no charge history or recurring rules
    Given a chequing account exists for "Subs Empty Owner"
    When the subscriptions summary is fetched
    Then the response status is 200
    And the subscriptions monthly total is 0.0
    And the subscriptions count is 0

  @Smoke
  Scenario: An active withdrawal rule with a merchant surfaces as a rule-based subscription
    Given a chequing account exists for "Subs Rule Owner"
    And an active recurring "WITHDRAWAL" rule with merchant "Netflix" and amount 15.99 and frequency "MONTHLY" exists for the account
    When the subscriptions summary is fetched
    Then the response status is 200
    And the subscriptions list includes merchant "Netflix" with source "rule" and monthly cost 15.99

  @Validation
  Scenario: Fetching the subscriptions summary requires authentication
    When the subscriptions summary is fetched without authentication
    Then the response status is 401
    And the error message is "Unauthorized"

  @Smoke
  Scenario: A charge that repeats every month is detected as a subscription
    Given a chequing account exists for "Maya Stone"
    And "Streamly" has charged the account every 30 days:
      | 15.00 | 15.00 | 15.00 |
    When the subscriptions summary is fetched
    Then the subscriptions count is 1
    And the subscriptions list includes merchant "Streamly" with source "detected" and monthly cost 15.00

  Scenario: A weekly charge is counted at its cost for a month
    Given a chequing account exists for "Noel Park"
    And "Veggie Box" has charged the account every 7 days:
      | 12.00 | 12.00 | 12.00 |
    When the subscriptions summary is fetched
    Then the subscriptions list includes merchant "Veggie Box" with source "detected" and monthly cost 52.00

  Scenario Outline: <case> is not a subscription
    Given a chequing account exists for "Olga Brandt"
    And "Corner Store" has charged the account every <days> days:
      | <first> | <second> | <third> |
    When the subscriptions summary is fetched
    Then the response status is 200
    And the subscriptions count is 0

    Examples:
      | case                               | days | first | second | third |
      | A charge with very different costs | 30   | 20.00 | 60.00  | 35.00 |
      | A charge every two months          | 60   | 15.00 | 15.00  | 15.00 |

  Scenario: Two charges are not enough to detect a subscription
    Given a chequing account exists for "Pavel Orlov"
    And "Streamly" has charged the account every 30 days:
      | 15.00 | 15.00 |
    When the subscriptions summary is fetched
    Then the response status is 200
    And the subscriptions count is 0

  @Recurring
  Scenario: A subscription that also has a recurring rule is counted once
    Given a chequing account exists for "Quinn Doyle"
    And "Streamly" has charged the account every 30 days:
      | 15.00 | 15.00 | 15.00 |
    And an active recurring "WITHDRAWAL" rule with merchant "streamly" and amount 15.00 and frequency "MONTHLY" exists for the account
    When the subscriptions summary is fetched
    Then the subscriptions count is 1
    And the subscriptions list includes merchant "Streamly" with source "both" and monthly cost 15.00
    And the subscriptions monthly total is 15.0
