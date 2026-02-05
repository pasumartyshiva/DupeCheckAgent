/**
 * @description Trigger for real-time duplicate prevention on Lead
 * @author Duplicate Intelligence Team
 * @date 2024
 */
trigger LeadDuplicatePrevention on Lead (before insert, before update) {
    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            DuplicatePreventionHandler.checkDuplicatesOnInsert(Trigger.new, 'Lead');
        } else if (Trigger.isUpdate) {
            DuplicatePreventionHandler.checkDuplicatesOnUpdate(Trigger.new, Trigger.oldMap, 'Lead');
        }
    }
}
