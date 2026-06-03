public with sharing class FlowMetadataService {
    
    // Gets the full metadata for a Flow by its API name
    // Returns the metadata as a String for Claude to analyze
    public static String getFlowMetadata(String flowApiName) {
        
        // Build the Tooling API endpoint URL
        String baseUrl = URL.getOrgDomainUrl().toExternalForm();
        String endpoint = baseUrl + '/services/data/v59.0/tooling/query/?q=' +
            EncodingUtil.urlEncode(
                'SELECT Id, Metadata FROM Flow WHERE Definition.DeveloperName = \'' +
                flowApiName + '\' ORDER BY CreatedDate DESC LIMIT 1',
                'UTF-8'
            );
        
        // Set up the HTTP request
        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('GET');
        req.setHeader('Authorization', 'Bearer ' + UserInfo.getSessionId());
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(120000); // 2 minute timeout
        
        // Make the callout
        Http http = new Http();
        HttpResponse res = http.send(req);
        
        // Check for errors
        if (res.getStatusCode() != 200) {
            throw new FlowMetadataException(
                'Tooling API callout failed. Status: ' + res.getStatusCode() + 
                ' Body: ' + res.getBody()
            );
        }
        
        // Parse the response
        Map<String, Object> responseMap = 
            (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        List<Object> records = (List<Object>) responseMap.get('records');
        
        // Check if the Flow was found
        if (records == null || records.isEmpty()) {
            throw new FlowMetadataException(
                'No Flow found with API name: ' + flowApiName
            );
        }
        
        // Extract and return the metadata
        Map<String, Object> flowRecord = (Map<String, Object>) records[0];
        Object metadata = flowRecord.get('Metadata');
        
        if (metadata == null) {
            throw new FlowMetadataException(
                'Flow found but Metadata field is empty for: ' + flowApiName
            );
        }
        
        // Return metadata as a JSON string for Claude
        return JSON.serialize(metadata);
    }
    
    // Custom exception class for meaningful error messages
    public class FlowMetadataException extends Exception {}
}