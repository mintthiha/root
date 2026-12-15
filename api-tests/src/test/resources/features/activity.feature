@Bloom @Activity
Feature: Activity Log

  Background:
    Given a chequing account exists for "Activity Owner"
    And the account has been funded with 500.00
    And 40.00 is withdrawn from the account with category "Dining"
    And there is a budget for "Dining"

  @Smoke
  Scenario: What the user does is logged, newest first
    Then the activity log "" shows:
      | BUDGET_CREATED         | Created $300/mo budget for Dining            |
      | TRANSACTION_WITHDRAWAL | Withdrew $40.00 from "Activity Owner"        |
      | TRANSACTION_DEPOSIT    | Deposited $500.00 to "Activity Owner"        |
      | ACCOUNT_CREATED        | Created a CHEQUING account "Activity Owner"  |

  Scenario: The log can be read oldest first and one page at a time
    Then the activity log "sort=date_asc&limit=2&offset=1" shows:
      | TRANSACTION_DEPOSIT    | Deposited $500.00 to "Activity Owner" |
      | TRANSACTION_WITHDRAWAL | Withdrew $40.00 from "Activity Owner" |
    And the activity log "sort=date_asc&limit=2&offset=1" counts 4 events in all

  Scenario: Filters narrow the log down, together too
    Then the activity log "group=TRANSACTION" counts 2 events in all
    And the activity log "action=CREATED" counts 2 events in all
    And the activity log "group=BUDGET&action=CREATED" counts 1 events in all
    And the activity log "search=WITHDREW" counts 1 events in all
    And the activity log "search=nothing like this" counts 0 events in all

  Scenario: Dates narrow the log down, one end of the range or both
    Then the activity log "start=2000-01-01&end=2100-01-01" counts 4 events in all
    And the activity log "start=2000-01-01&end=2001-01-01" counts 0 events in all
    And the activity log "start=2000-01-01" counts 4 events in all
    And the activity log "start=2100-01-01" counts 0 events in all
    And the activity log "end=2000-01-01" counts 0 events in all

  Scenario: Symbols are searched for as they are typed
    Then the activity log "search=%25" counts 0 events in all
    And the activity log "search=_" counts 0 events in all
    And the activity log "search=$40" counts 1 events in all

  Scenario: Category changes have their own filter
    Given the category "Dining" is renamed to "Eating Out"
    Then the activity log "group=CATEGORY" counts 1 events in all
    And the activity log "group=CATEGORIZATION_RULE" counts 0 events in all

  @RiskManagement
  Scenario: Another user sees none of it
    Then another user's activity log is empty

  @Validation
  Scenario Outline: The unknown filter <query> is rejected
    When the activity log is opened with "<query>"
    Then the response status is 400

    Examples:
      | query            |
      | group=UNKNOWN    |
      | action=UNKNOWN   |
      | sort=UNKNOWN     |
      | start=someday    |
