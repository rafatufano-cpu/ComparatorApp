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
            
            // Step 3 — System prompt (hardcoded for now; will move to Custom Metadata)
            String systemPrompt = 'You are an expert Salesforce Flow architect. ' +
                'Analyze the provided Flow metadata and return a JSON response with: ' +
                'healthScore (0-100 integer), findings (array of objects with fields: ' +
                'findingType, severity, elementName, description, suggestedFix, confidence), ' +
                'and mergeSuggestions (array of objects with fields: relatedFlowApiName, ' +
                'suggestionType, similarityScore, rationale). ' +
                'Return only valid JSON, no markdown, no preamble.';
            
            // Step 4 — Send to Claude and get the analysis back
            String claudeResponse = ClaudeCalloutService.sendMessage(
                systemPrompt,
                flowMetadata
            );
            
            // Step 5 — Parse the response and save findings + suggestions as records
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