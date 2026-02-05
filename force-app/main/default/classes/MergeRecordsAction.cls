/**
 * @description Agentforce Invocable Action for record merging
 *              Exposes intelligent merge capabilities to Flows and Agentforce
 * @author Duplicate Intelligence Team
 * @date 2024
 */
public with sharing class MergeRecordsAction {

    /**
     * @description Main invocable method for merging records
     * @param requests List of merge requests
     * @return List of merge results
     */
    @InvocableMethod(
        label='Merge Duplicate Records'
        description='AI-powered intelligent record merging for any configured object'
        category='Duplicate Intelligence'
    )
    public static List<Result> mergeRecords(List<Request> requests) {
        List<Result> results = new List<Result>();

        for (Request req : requests) {
            Result result = new Result();

            try {
                // Validate inputs
                if (req.masterId == null) {
                    throw new MergeEngine.MergeException('Master record ID is required');
                }
                if (req.duplicateIds == null || req.duplicateIds.isEmpty()) {
                    throw new MergeEngine.MergeException('At least one duplicate record ID is required');
                }

                // Build merge options
                Map<String, Object> mergeOptions = new Map<String, Object>();
                if (req.preserveOldestCreatedDate != null) {
                    mergeOptions.put('preserveOldestCreatedDate', req.preserveOldestCreatedDate);
                }
                if (req.transferRelatedRecords != null) {
                    mergeOptions.put('transferRelatedRecords', req.transferRelatedRecords);
                }
                if (req.createAuditLog != null) {
                    mergeOptions.put('createAuditLog', req.createAuditLog);
                }

                // Perform merge
                MergeEngine.MergeResult mergeResult = MergeEngine.mergeRecords(
                    req.masterId,
                    req.duplicateIds,
                    mergeOptions
                );

                result.success = mergeResult.success;
                result.masterId = mergeResult.masterId;
                result.mergedCount = mergeResult.duplicateIds.size();
                result.relatedRecordsTransferred = mergeResult.relatedRecordsTransferred;
                result.message = 'Successfully merged ' + result.mergedCount + ' records';

                if (!mergeResult.success) {
                    result.errorMessage = mergeResult.errorMessage;
                    result.message = 'Merge failed: ' + mergeResult.errorMessage;
                }

            } catch (Exception e) {
                result.success = false;
                result.errorMessage = e.getMessage();
                result.message = 'Error: ' + e.getMessage();
            }

            results.add(result);
        }

        return results;
    }

    /**
     * @description Input request wrapper for invocable action
     */
    public class Request {
        @InvocableVariable(
            required=true
            label='Master Record ID'
            description='ID of the record to keep as the master'
        )
        public Id masterId;

        @InvocableVariable(
            required=true
            label='Duplicate Record IDs'
            description='List of IDs to merge into the master record'
        )
        public List<Id> duplicateIds;

        @InvocableVariable(
            required=false
            label='Preserve Oldest Created Date'
            description='Keep the oldest created date from merged records'
        )
        public Boolean preserveOldestCreatedDate;

        @InvocableVariable(
            required=false
            label='Transfer Related Records'
            description='Transfer related records to the master'
        )
        public Boolean transferRelatedRecords;

        @InvocableVariable(
            required=false
            label='Create Audit Log'
            description='Create an audit log entry for the merge'
        )
        public Boolean createAuditLog;
    }

    /**
     * @description Output result wrapper for invocable action
     */
    public class Result {
        @InvocableVariable(label='Success')
        public Boolean success;

        @InvocableVariable(label='Master Record ID')
        public Id masterId;

        @InvocableVariable(label='Merged Count')
        public Integer mergedCount;

        @InvocableVariable(label='Related Records Transferred')
        public Integer relatedRecordsTransferred;

        @InvocableVariable(label='Error Message')
        public String errorMessage;

        @InvocableVariable(label='Message')
        public String message;

        public Result() {
            this.success = false;
            this.mergedCount = 0;
            this.relatedRecordsTransferred = 0;
        }
    }
}
