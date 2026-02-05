/**
 * @description Agentforce Invocable Action for duplicate detection
 *              Exposes duplicate detection capabilities to Flows and Agentforce
 *              Uses Hybrid mode: Fast algorithmic pre-filter + Atlas AI verification
 * @author Duplicate Intelligence Team
 * @date 2024
 */
public with sharing class FindPotentialDuplicatesAction {

    /**
     * @description Main invocable method for duplicate detection
     *              Uses Hybrid mode for optimal enterprise performance
     * @param requests List of detection requests
     * @return List of detection results
     */
    @InvocableMethod(
        label='Find Potential Duplicates'
        description='AI-powered duplicate detection using Hybrid mode: fast algorithmic pre-filter with Atlas Engine AI verification for accuracy.'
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

                Set<Id> recordIds = req.recordId != null ? new Set<Id>{req.recordId} : null;

                // Execute Hybrid detection: Algorithmic pre-filter + AI verification
                AIDetectionEngine.AIAnalysisResult aiResult =
                    AIDetectionEngine.detectDuplicatesHybrid(req.objectName, recordIds);

                List<DuplicateDetectionEngine.DuplicateSet> duplicates = aiResult.duplicateSets;
                result.usedAI = aiResult.usedAI;
                result.aiModel = aiResult.aiModel;
                result.processingTimeMs = aiResult.processingTimeMs;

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
                result.detectionMode = 'Hybrid';
                result.message = 'Found ' + filteredDuplicates.size() + ' duplicate sets using Hybrid AI detection';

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
     *              Simplified for enterprise use - Hybrid mode is always used
     */
    public class Request {
        @InvocableVariable(
            required=false
            label='Record ID'
            description='Specific record ID to check for duplicates (optional - leave blank to scan all)'
        )
        public Id recordId;

        @InvocableVariable(
            required=true
            label='Object API Name'
            description='API name of the object to scan for duplicates (e.g., Account, Contact, Lead)'
        )
        public String objectName;

        @InvocableVariable(
            required=false
            label='Confidence Threshold'
            description='Minimum confidence score (0-100) to report duplicates. Default: uses config value.'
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

        @InvocableVariable(label='Used AI')
        public Boolean usedAI;

        @InvocableVariable(label='AI Model')
        public String aiModel;

        @InvocableVariable(label='Detection Mode')
        public String detectionMode;

        @InvocableVariable(label='Processing Time (ms)')
        public Long processingTimeMs;

        public Result() {
            this.duplicateSets = new List<DuplicateDetectionEngine.DuplicateSet>();
            this.totalDuplicatesFound = 0;
            this.highConfidenceCount = 0;
            this.success = false;
            this.usedAI = false;
        }
    }
}
