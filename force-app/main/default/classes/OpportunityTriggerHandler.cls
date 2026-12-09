/**
 * Handles Opportunity trigger events. On insert, creates a follow-up Task for the
 * Opportunity Owner on every Opportunity whose Amount exceeds the high-value threshold.
 */
public with sharing class OpportunityTriggerHandler {
    @TestVisible
    private static final Decimal HIGH_VALUE_THRESHOLD = 100000;
    @TestVisible
    private static final String FOLLOW_UP_SUBJECT = 'High Value Opportunity Follow-up';

    /**
     * Creates one follow-up Task per newly inserted high-value Opportunity in a single
     * bulk DML. A Task that fails to save adds an error to its source Opportunity.
     *
     * @param newOpportunities The Trigger.new list of inserted Opportunities.
     * @example
     * new OpportunityTriggerHandler().afterInsert(Trigger.new);
     */
    public void afterInsert(List<Opportunity> newOpportunities) {
        if (newOpportunities == null || newOpportunities.isEmpty()) {
            return;
        }

        List<Opportunity> highValueOpportunities = filterHighValue(newOpportunities);
        if (highValueOpportunities.isEmpty()) {
            return;
        }

        List<Task> followUpTasks = buildFollowUpTasks(highValueOpportunities);
        List<Database.SaveResult> saveResults = Database.insert(followUpTasks, false, AccessLevel.USER_MODE);
        reportFailures(saveResults, highValueOpportunities);
    }

    private List<Opportunity> filterHighValue(List<Opportunity> opportunities) {
        List<Opportunity> highValueOpportunities = new List<Opportunity>();
        for (Opportunity opportunity : opportunities) {
            if (opportunity.Amount != null && opportunity.Amount > HIGH_VALUE_THRESHOLD) {
                highValueOpportunities.add(opportunity);
            }
        }
        return highValueOpportunities;
    }

    private List<Task> buildFollowUpTasks(List<Opportunity> opportunities) {
        List<Task> followUpTasks = new List<Task>();
        for (Opportunity opportunity : opportunities) {
            followUpTasks.add(new Task(
                Subject = FOLLOW_UP_SUBJECT,
                OwnerId = opportunity.OwnerId,
                WhatId = opportunity.Id
            ));
        }
        return followUpTasks;
    }

    private void reportFailures(List<Database.SaveResult> saveResults, List<Opportunity> sourceOpportunities) {
        for (Integer i = 0; i < saveResults.size(); i++) {
            Database.SaveResult result = saveResults[i];
            if (result.isSuccess()) {
                continue;
            }
            List<Database.Error> errors = result.getErrors();
            String detail = errors.isEmpty() ? 'Unknown error' : errors[0].getMessage();
            sourceOpportunities[i].addError('Unable to create the high value follow-up Task: ' + detail);
        }
    }
}
