/**
 * @description Agentforce Invocable Action for duplicate detection
 * @author Duplicate Intelligence Team
 */
public class FindPotentialDuplicatesAction {
    
    @InvocableMethod(
        label='Find Potential Duplicates'
        description='AI-powered duplicate detection for Agentforce'
        category='Duplicate Intelligence'
    )
    public static List<Result> findDuplicates(List<Request> requests) {
        List<Result> results = new List<Result>();
        
        for (Request req : requests) {
            Result result = new Result();
            
            try {
                List<DuplicateDetectionEngine.DuplicateSet> duplicates = 
                    DuplicateDetectionEngine.detectDuplicates(
                        req.objectName,
                        new Set<Id>{req.recordId}
                    );
                
                result.duplicateSets = duplicates;
                result.totalDuplicatesFound = duplicates.size();
                result.highConfidenceCount = countHighConfidence(duplicates);
                result.success = true;
                
            } catch (Exception e) {
                result.success = false;
                result.errorMessage = e.getMessage();
            }
            
            results.add(result);
        }
        
        return results;
    }
    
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
    
    public class Request {
        @InvocableVariable(required=true label='Record ID')
        public Id recordId;
        
        @InvocableVariable(required=true label='Object API Name')
        public String objectName;
        
        @InvocableVariable(label='Confidence Threshold')
        public Decimal confidenceThreshold = 75.0;
    }
    
    public class Result {
        @InvocableVariable
        public List<DuplicateDetectionEngine.DuplicateSet> duplicateSets;
        
        @InvocableVariable
        public Integer totalDuplicatesFound;
        
        @InvocableVariable
        public Integer highConfidenceCount;
        
        @InvocableVariable
        public Boolean success;
        
        @InvocableVariable
        public String errorMessage;
    }
}
