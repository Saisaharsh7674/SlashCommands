/**
 * Opportunity trigger. Routes events to OpportunityTriggerHandler; contains no business logic.
 */
trigger OpportunityTrigger on Opportunity (after insert) {
    OpportunityTriggerHandler handler = new OpportunityTriggerHandler();

    if (Trigger.isAfter && Trigger.isInsert) {
        handler.afterInsert(Trigger.new);
    }
}
