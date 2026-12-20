@Bloom @Profile
Feature: Profile Preferences

  @Smoke @Notifications
  Scenario: Notification preferences are saved
    Given the user has a profile
    When the notification preferences are changed to:
      | billRemindersEnabled     | true         |
      | billReminderLeadDays     | 7            |
      | lowBalanceThreshold      | 250          |
      | goalMilestonePercentages | [90, 25, 25] |
    Then the response status is 200
    When the current profile is fetched
    Then the profile shows:
      | billRemindersEnabled     | true     |
      | billReminderLeadDays     | 7        |
      | lowBalanceThreshold      | 250      |
      | goalMilestonePercentages | [25, 90] |

  @Notifications
  Scenario: Changing one notification preference keeps the others
    Given the user has a profile
    And the notification preferences are changed to:
      | billReminderLeadDays | 7 |
    When the notification preferences are changed to:
      | lowBalanceAlertsEnabled | false |
    Then the profile shows:
      | billReminderLeadDays    | 7     |
      | lowBalanceAlertsEnabled | false |

  @Validation @Notifications
  Scenario Outline: The notification preference <field> cannot be <value>
    Given the user has a profile
    When the notification preferences are changed to:
      | <field> | <value> |
    Then the response status is 400
    And the error message is "<error>"

    Examples:
      | field                    | value   | error                                                            |
      | billReminderLeadDays     | 31      | billReminderLeadDays must be at most 30                          |
      | lowBalanceThreshold      | -1      | lowBalanceThreshold must be at least 0                           |
      | lowBalanceAlertsEnabled  | yes     | lowBalanceAlertsEnabled must be a boolean                        |
      | goalMilestonePercentages | []      | goalMilestonePercentages must contain at least one milestone     |
      | goalMilestonePercentages | [0, 50] | goalMilestonePercentages must contain integers between 1 and 100 |

  @Smoke
  Scenario: Income, pay cycle and financial goal are saved, then cleared
    Given the user has a profile
    When the financial details are changed to:
      | monthlyTakeHomeIncome | 4200       |
      | payFrequency          | BIWEEKLY   |
      | nextPayday            | 2027-01-08 |
      | primaryFinancialGoal  | FIRST_HOME |
    Then the response status is 200
    When the current profile is fetched
    Then the profile shows:
      | monthlyTakeHomeIncome | 4200       |
      | payFrequency          | BIWEEKLY   |
      | nextPayday            | 2027-01-08 |
      | primaryFinancialGoal  | FIRST_HOME |
    When the financial details are changed to:
      | payFrequency | MONTHLY |
    Then the profile shows:
      | monthlyTakeHomeIncome |         |
      | payFrequency          | MONTHLY |
      | nextPayday            |         |
      | primaryFinancialGoal  |         |

  @Validation
  Scenario Outline: The financial detail <field> cannot be <value>
    Given the user has a profile
    When the financial details are changed to:
      | <field> | <value> |
    Then the response status is 400
    And the error message is "<error>"

    Examples:
      | field                 | value      | error                                                               |
      | monthlyTakeHomeIncome | -5         | monthlyTakeHomeIncome must be at least 0                            |
      | payFrequency          | DAILY      | payFrequency must be one of: WEEKLY, BIWEEKLY, SEMIMONTHLY, MONTHLY |
      | nextPayday            | 2026-02-31 | nextPayday must be a valid calendar date                            |

  @Validation
  Scenario: Preferences cannot be saved before there is a profile
    When the notification preferences are changed to:
      | billReminderLeadDays | 7 |
    Then the response status is 404
    And the error message is "Profile not found"
