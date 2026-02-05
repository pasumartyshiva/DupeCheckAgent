/**
 * @description Trigger for real-time duplicate prevention on Contact
 * @author Duplicate Intelligence Team
 * @date 2024
 */
trigger ContactDuplicatePrevention on Contact (before insert, before update) {
    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            DuplicatePreventionHandler.checkDuplicatesOnInsert(Trigger.new, 'Contact');
        } else if (Trigger.isUpdate) {
            DuplicatePreventionHandler.checkDuplicatesOnUpdate(Trigger.new, Trigger.oldMap, 'Contact');
        }
    }
}
