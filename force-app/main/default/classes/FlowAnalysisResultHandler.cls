public with sharing class FlowAnalysisResultHandler {
    
    // Takes Claude's JSON response and saves it as Salesforce records
    public static void processResponse(Id analysisId, String claudeResponseJson) {
        
        // Parse the JSON response from Claude
        Map<String, Object> responseMap = 
            (Map<String, Object>) JSON.deserializeUntyped(claudeResponseJson);
        
        // Update the health score on the parent Flow Analysis record
        Integer healthScore = (Integer) responseMap.get('healthScore');
        Flow_Analysis__c analysis = new Flow_Analysis__c(
            Id = analysisId,
            Overall_Health_Score__c = healthScore,
            Analysis_Status__c = 'Complete',
            Last_Analyzed__c = DateTime.now()
        );
        update analysis;
        
        // Build the list of Flow Finding records
        List<Flow_Finding__c> findings = new List<Flow_Finding__c>();
        List<Object> findingsList = (List<Object>) responseMap.get('findings');
        
        if (findingsList != null && !findingsList.isEmpty()) {
            for (Object findingObj : findingsList) {
                Map<String, Object> finding = (Map<String, Object>) findingObj;
                
                Flow_Finding__c findingRecord = new Flow_Finding__c(
                    Analysis__c = analysisId,
                    Finding_Type__c = (String) finding.get('findingType'),
                    Severity__c = (String) finding.get('severity'),
                    Element_Name__c = (String) finding.get('elementName'),
                    Description__c = (String) finding.get('description'),
                    Suggested_Fix__c = (String) finding.get('suggestedFix'),
                    AI_Confidence__c = (finding.get('confidence') != null) ? 
                        (Decimal) finding.get('confidence') * 100 : null
                );
                findings.add(findingRecord);
            }
        }
        
        // Insert all findings in one DML operation
        if (!findings.isEmpty()) {
            insert findings;
        }
        
        // Build the list of Merge Suggestion records
        List<Flow_Merge_Suggestion__c> suggestions = new List<Flow_Merge_Suggestion__c>();
        List<Object> suggestionsList = (List<Object>) responseMap.get('mergeSuggestions');
        
        if (suggestionsList != null && !suggestionsList.isEmpty()) {
            for (Object suggestionObj : suggestionsList) {
                Map<String, Object> suggestion = (Map<String, Object>) suggestionObj;
                
                Flow_Merge_Suggestion__c suggestionRecord = new Flow_Merge_Suggestion__c(
                    Primary_Analysis__c = analysisId,
                    Related_Flow_API_Name__c = (String) suggestion.get('relatedFlowApiName'),
                    Suggestion_Type__c = (String) suggestion.get('suggestionType'),
                    Similarity_Score__c = (suggestion.get('similarityScore') != null) ?
                        (Decimal) suggestion.get('similarityScore') * 100 : null,
                    Rationale__c = (String) suggestion.get('rationale'),
                    Admin_Decision__c = 'Pending'
                );
                suggestions.add(suggestionRecord);
            }
        }
        
        // Insert all suggestions in one DML operation
        if (!suggestions.isEmpty()) {
            insert suggestions;
        }
    }
}