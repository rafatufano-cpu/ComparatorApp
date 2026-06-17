public with sharing class ClaudeCalloutService {
    
    // Sends a message to Claude and returns the response as a String
    public static String sendMessage(String systemPrompt, String userMessage) {
        
        // Get the API key from Custom Settings
        Cleanup_App_Settings__c settings = Cleanup_App_Settings__c.getOrgDefaults();
        String apiKey = settings.Claude_API_Key__c;
        
        if (String.isBlank(apiKey)) {
            throw new ClaudeCalloutException('Claude API key not found in Cleanup App Settings');
        }
        
        // Build the request body
        Map<String, Object> requestBody = new Map<String, Object>{
            'model' => 'claude-sonnet-4-20250514',
            'max_tokens' => 4000,
            'system' => systemPrompt,
            'messages' => new List<Object>{
                new Map<String, Object>{
                    'role' => 'user',
                    'content' => userMessage
                }
            }
        };
        
        // Set up the HTTP request directly to Anthropic
        HttpRequest req = new HttpRequest();
        req.setEndpoint('https://api.anthropic.com/v1/messages');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('x-api-key', apiKey);
        req.setHeader('anthropic-version', '2023-06-01');
        req.setBody(JSON.serialize(requestBody));
        req.setTimeout(120000); // 2 minute timeout
        
        // Make the callout
        Http http = new Http();
        HttpResponse res = http.send(req);
        
        // Check for errors
        if (res.getStatusCode() != 200) {
            throw new ClaudeCalloutException(
                'Claude API callout failed. Status: ' + res.getStatusCode() +
                ' Body: ' + res.getBody()
            );
        }
        
        // Parse the response and extract Claude's text
        Map<String, Object> responseMap = 
            (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        List<Object> content = (List<Object>) responseMap.get('content');
        Map<String, Object> firstBlock = (Map<String, Object>) content[0];
        String responseText = (String) firstBlock.get('text');
        
        if (String.isBlank(responseText)) {
            throw new ClaudeCalloutException('Claude returned an empty response');
        }
        
        return responseText;
    }
    
    // Custom exception class for meaningful error messages
    public class ClaudeCalloutException extends Exception {}
}