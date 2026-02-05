/**
 * @description Trigger for real-time duplicate prevention on Account
 * @author Duplicate Intelligence Team
 * @date 2024
 */
trigger AccountDuplicatePrevention on Account (before insert, before update) {
    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            DuplicatePreventionHandler.checkDuplicatesOnInsert(Trigger.new, 'Account');
        } else if (Trigger.isUpdate) {
            DuplicatePreventionHandler.checkDuplicatesOnUpdate(Trigger.new, Trigger.oldMap, 'Account');
        }
    }
}
