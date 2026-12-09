/**
 * Tests for OpportunityTrigger / OpportunityTriggerHandler: follow-up Task creation for
 * high-value Opportunities above, at, and below the threshold, null Amount, and bulk inserts.
 */
@isTest
private class OpportunityTriggerHandlerTest {
    private static final String TEST_STAGE = 'Qualification';
    private static final Integer BULK_COUNT = 251;
    private static final Decimal ABOVE_THRESHOLD = OpportunityTriggerHandler.HIGH_VALUE_THRESHOLD + 1;
    private static final Decimal BELOW_THRESHOLD = OpportunityTriggerHandler.HIGH_VALUE_THRESHOLD - 1;

    @isTest
    static void shouldCreateFollowUpTask_WhenAmountAboveThreshold() {
        // Given
        List<Opportunity> opportunities = buildOpportunities(1, ABOVE_THRESHOLD);

        // When
        Test.startTest();
        insert opportunities;
        Test.stopTest();

        // Then
        Opportunity inserted = [SELECT Id, OwnerId FROM Opportunity WHERE Id = :opportunities[0].Id];
        List<Task> tasks = queryFollowUpTasks(new Set<Id>{ inserted.Id });
        Assert.areEqual(1, tasks.size(), 'Exactly one follow-up Task should be created');
        Assert.areEqual(OpportunityTriggerHandler.FOLLOW_UP_SUBJECT, tasks[0].Subject, 'Task subject should match');
        Assert.areEqual(inserted.OwnerId, tasks[0].OwnerId, 'Task should be owned by the Opportunity Owner');
        Assert.areEqual(inserted.Id, tasks[0].WhatId, 'Task should be related to the Opportunity');
    }

    @isTest
    static void shouldNotCreateTask_WhenAmountEqualsThreshold() {
        // Given
        List<Opportunity> opportunities = buildOpportunities(1, OpportunityTriggerHandler.HIGH_VALUE_THRESHOLD);

        // When
        Test.startTest();
        insert opportunities;
        Test.stopTest();

        // Then
        Assert.areEqual(0, queryFollowUpTasks(collectIds(opportunities)).size(),
            'No Task should be created when Amount equals the threshold');
    }

    @isTest
    static void shouldNotCreateTask_WhenAmountBelowThreshold() {
        // Given
        List<Opportunity> opportunities = buildOpportunities(1, BELOW_THRESHOLD);

        // When
        Test.startTest();
        insert opportunities;
        Test.stopTest();

        // Then
        Assert.areEqual(0, queryFollowUpTasks(collectIds(opportunities)).size(),
            'No Task should be created when Amount is below the threshold');
    }

    @isTest
    static void shouldNotCreateTask_WhenAmountIsNull() {
        // Given
        List<Opportunity> opportunities = buildOpportunities(1, null);

        // When
        Test.startTest();
        insert opportunities;
        Test.stopTest();

        // Then
        Assert.areEqual(0, queryFollowUpTasks(collectIds(opportunities)).size(),
            'No Task should be created when Amount is null');
    }

    @isTest
    static void shouldCreateOneTaskPerOpportunity_WhenBulkInsertAboveThreshold() {
        // Given
        List<Opportunity> opportunities = buildOpportunities(BULK_COUNT, ABOVE_THRESHOLD);

        // When
        Test.startTest();
        insert opportunities;
        Test.stopTest();

        // Then
        List<Task> tasks = queryFollowUpTasks(collectIds(opportunities));
        Assert.areEqual(BULK_COUNT, tasks.size(), 'One follow-up Task should be created per Opportunity');
        Set<Id> relatedIds = new Set<Id>();
        for (Task followUp : tasks) {
            relatedIds.add(followUp.WhatId);
        }
        Assert.areEqual(BULK_COUNT, relatedIds.size(), 'Each Opportunity should have its own Task');
    }

    @isTest
    static void shouldCreateTasksOnlyForQualifying_WhenMixedAmounts() {
        // Given
        List<Opportunity> highValue = buildOpportunities(2, ABOVE_THRESHOLD);
        List<Opportunity> lowValue = buildOpportunities(3, BELOW_THRESHOLD);
        List<Opportunity> opportunities = new List<Opportunity>();
        opportunities.addAll(highValue);
        opportunities.addAll(lowValue);

        // When
        Test.startTest();
        insert opportunities;
        Test.stopTest();

        // Then
        Assert.areEqual(highValue.size(), queryFollowUpTasks(collectIds(opportunities)).size(),
            'Only Opportunities above the threshold should get a Task');
    }

    @isTest
    static void shouldDoNothing_WhenInputIsEmpty() {
        // When
        Test.startTest();
        new OpportunityTriggerHandler().afterInsert(new List<Opportunity>());
        new OpportunityTriggerHandler().afterInsert(null);
        Test.stopTest();

        // Then
        Assert.areEqual(0, [SELECT COUNT() FROM Task WHERE Subject = :OpportunityTriggerHandler.FOLLOW_UP_SUBJECT],
            'No Task should be created for empty or null input');
    }

    private static List<Opportunity> buildOpportunities(Integer count, Decimal amount) {
        List<Opportunity> opportunities = TestDataFactory.createOpportunities(count, false);
        for (Opportunity opportunity : opportunities) {
            opportunity.StageName = TEST_STAGE;
            opportunity.Amount = amount;
        }
        return opportunities;
    }

    private static Set<Id> collectIds(List<Opportunity> opportunities) {
        return new Map<Id, Opportunity>(opportunities).keySet();
    }

    private static List<Task> queryFollowUpTasks(Set<Id> opportunityIds) {
        return [
            SELECT Id, Subject, OwnerId, WhatId
            FROM Task
            WHERE WhatId IN :opportunityIds AND Subject = :OpportunityTriggerHandler.FOLLOW_UP_SUBJECT
        ];
    }
}
