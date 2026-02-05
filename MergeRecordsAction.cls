/**
 * @description Agentforce Invocable Action for record merging
 * @author Duplicate Intelligence Team
 */
public class MergeRecordsAction {
    
    @InvocableMethod(
        label='Merge Duplicate Records'
        description='AI-powered intelligent record merging for Agentforce'
        category='Duplicate Intelligence'
    )
    public static List<r> mergeRecords(List<Request> requests) {
        List<r> results = new List<r>();
        
        for (Request req : requests) {
            Result result = new Result();
            
            try {
                MergeEngine.MergeResult mergeResult = MergeEngine.mergeRecords(
                    req.masterId,
                    req.duplicateIds,
                    req.mergeOptions != null ? req.mergeOptions : new Map<String, Object>()
                );
                
                result.success = true;
                result.masterId = mergeResult.masterId;
                result.mergedCount = mergeResult.duplicateIds.size();
                result.relatedRecordsTransferred = mergeResult.relatedRecordsTransferred;
                
            } catch (Exception e) {
                result.success = false;
                result.errorMessage = e.getMessage();
            }
            
            results.add(result);
        }
        
        return results;
    }
    
    public class Request {
        @InvocableVariable(required=true label='Master Record ID')
        public Id masterId;
        
        @InvocableVariable(required=true label='Duplicate Record IDs')
        public List<Id> duplicateIds;
        
        @InvocableVariable(label='Merge Options')
        public Map<String, Object> mergeOptions;
    }
    
    public class Result {
        @InvocableVariable
        public Boolean success;
        
        @InvocableVariable
        public Id masterId;
        
        @InvocableVariable
        public Integer mergedCount;
        
        @InvocableVariable
        public Integer relatedRecordsTransferred;
        
        @InvocableVariable
        public String errorMessage;
    }
}
