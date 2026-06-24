public with sharing class FlowAnalysisQueueable implements Queueable, Database.AllowsCallouts {
    
    private Id analysisId;
    private String flowApiName;
    
    public FlowAnalysisQueueable(Id analysisId, String flowApiName) {
        this.analysisId = analysisId;
        this.flowApiName = flowApiName;
    }
    
    public void execute(QueueableContext context) {
        
        try {
            // Step 1 — Mark the analysis as In Progress
            update new Flow_Analysis__c(
                Id = analysisId,
                Analysis_Status__c = 'In Progress'
            );
            
            // Step 2 — Pull the Flow metadata from the Tooling API
            String flowMetadata = FlowMetadataService.getFlowMetadata(flowApiName);
            
            // Step 3 — MOCK RESPONSE (replace with real Claude callout when credits added)
            // String systemPrompt = 'You are an expert Salesforce Flow architect...';
            // String claudeResponse = ClaudeCalloutService.sendMessage(systemPrompt, flowMetadata);
            
            String claudeResponse = '{'
                + '"healthScore": 72,'
                + '"findings": ['
                + '{'
                + '"findingType": "Best Practice",'
                + '"severity": "Medium",'
                + '"elementName": "Start",'
                + '"description": "This flow has no entry conditions set which means it triggers on every record save regardless of what changed.",'
                + '"suggestedFix": "Add entry conditions to limit when this flow fires and avoid unnecessary processing.",'
                + '"confidence": 0.85'
                + '},'
                + '{'
                + '"findingType": "Performance",'
                + '"severity": "High",'
                + '"elementName": "Get_Records",'
                + '"description": "Queries inside loops cause repeated SOQL calls which can hit governor limits at scale.",'
                + '"suggestedFix": "Move all Get Records elements outside of any loops and collect the data before entering the loop.",'
                + '"confidence": 0.92'
                + '}'
                + '],'
                + '"mergeSuggestions": []'
                + '}';
            
            // Step 4 — Parse the response and save findings as records
            FlowAnalysisResultHandler.processResponse(analysisId, claudeResponse);
            
        } catch (Exception e) {
            
            // On any failure — mark the record Failed
            update new Flow_Analysis__c(
                Id = analysisId,
                Analysis_Status__c = 'Failed'
            );
        }
    }
}