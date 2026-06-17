public with sharing class FlowAnalysisController {
    
    // Called by the LWC button — creates the analysis record and starts the job
    @AuraEnabled
    public static Id startAnalysis(String flowApiName) {
        try {
            // Create the Flow Analysis record with status Pending
            Flow_Analysis__c analysis = new Flow_Analysis__c(
                Flow_API_Name__c = flowApiName,
                Analysis_Status__c = 'Pending',
                Analyzed_By__c = UserInfo.getUserId()
            );
            insert analysis;
            
            // Enqueue the async job passing the record Id and flow name
            System.enqueueJob(new FlowAnalysisQueueable(analysis.Id, flowApiName));
            
            // Return the record Id so the LWC can poll it
            return analysis.Id;
            
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    // Called by the LWC every few seconds to check progress
    @AuraEnabled
    public static Flow_Analysis__c getAnalysisStatus(Id recordId) {
        try {
            return [
                SELECT Id,
                       Analysis_Status__c,
                       Overall_Health_Score__c,
                       Last_Analyzed__c,
                       Flow_API_Name__c,
                       Flow_Type__c,
                       Element_Count__c
                FROM Flow_Analysis__c
                WHERE Id = :recordId
                LIMIT 1
            ];
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}