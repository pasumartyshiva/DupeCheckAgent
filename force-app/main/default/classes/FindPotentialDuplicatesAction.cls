/**
 * @description Agentforce Invocable Action for duplicate detection
 *              Exposes duplicate detection capabilities to Flows and Agentforce
 * @author Duplicate Intelligence Team
 * @date 2024
 */
public with sharing class FindPotentialDuplicatesAction {

    /**
     * @description Main invocable method for duplicate detection
     * @param requests List of detection requests
     * @return List of detection results
     */
    @InvocableMethod(
        label='Find Potential Duplicates'
        description='AI-powered duplicate detection for any configured object'
        category='Duplicate Intelligence'
    )
    public static List<Result> findDuplicates(List<Request> requests) {
        List<Result> results = new List<Result>();

        for (Request req : requests) {
            Result result = new Result();

            try {
                // Validate inputs
                if (String.isBlank(req.objectName)) {
                    throw new DuplicateDetectionEngine.DuplicateDetectionException('Object name is required');
                }

                List<DuplicateDetectionEngine.DuplicateSet> duplicates;

                // Check if scanning specific record or all records
                if (req.recordId != null) {
                    duplicates = DuplicateDetectionEngine.detectDuplicates(
                        req.objectName,
                        new Set<Id>{req.recordId}
                    );
                } else {
                    duplicates = DuplicateDetectionEngine.scanAllRecords(req.objectName);
                }

                // Filter by confidence threshold if specified
                Decimal threshold = req.confidenceThreshold != null ?
                    req.confidenceThreshold :
                    DuplicateConfigService.getInstance().getConfidenceThreshold(req.objectName);

                List<DuplicateDetectionEngine.DuplicateSet> filteredDuplicates =
                    new List<DuplicateDetectionEngine.DuplicateSet>();

                for (DuplicateDetectionEngine.DuplicateSet dupSet : duplicates) {
                    if (dupSet.confidenceScore >= threshold) {
                        filteredDuplicates.add(dupSet);
                    }
                }

                result.duplicateSets = filteredDuplicates;
                result.totalDuplicatesFound = filteredDuplicates.size();
                result.highConfidenceCount = countHighConfidence(filteredDuplicates);
                result.success = true;
                result.message = 'Found ' + filteredDuplicates.size() + ' duplicate sets';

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
     * @description Count high confidence duplicates (95%+)
     * @param duplicates List of duplicate sets
     * @return Count of high confidence sets
     */
    private static Integer countHighConfidence(
        List<DuplicateDetectionEngine.DuplicateSet> duplicates
    ) {
        Integer count = 0;
        for (DuplicateDetectionEngine.DuplicateSet dupSet : duplicates) {
            if (dupSet.confidenceScore >= 95) {
                count++;
            }
        }
        return count;
    }

    /**
     * @description Input request wrapper for invocable action
     */
    public class Request {
        @InvocableVariable(
            required=false
            label='Record ID'
            description='Specific record ID to check for duplicates (optional)'
        )
        public Id recordId;

        @InvocableVariable(
            required=true
            label='Object API Name'
            description='API name of the object to scan for duplicates'
        )
        public String objectName;

        @InvocableVariable(
            required=false
            label='Confidence Threshold'
            description='Minimum confidence score to report (default from config)'
        )
        public Decimal confidenceThreshold;
    }

    /**
     * @description Output result wrapper for invocable action
     */
    public class Result {
        @InvocableVariable(label='Duplicate Sets')
        public List<DuplicateDetectionEngine.DuplicateSet> duplicateSets;

        @InvocableVariable(label='Total Duplicates Found')
        public Integer totalDuplicatesFound;

        @InvocableVariable(label='High Confidence Count')
        public Integer highConfidenceCount;

        @InvocableVariable(label='Success')
        public Boolean success;

        @InvocableVariable(label='Error Message')
        public String errorMessage;

        @InvocableVariable(label='Message')
        public String message;

        public Result() {
            this.duplicateSets = new List<DuplicateDetectionEngine.DuplicateSet>();
            this.totalDuplicatesFound = 0;
            this.highConfidenceCount = 0;
            this.success = false;
        }
    }
}
