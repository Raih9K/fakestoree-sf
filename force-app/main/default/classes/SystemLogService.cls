/**
 * Centralized System Logging Service
 * Logs errors, warnings, and info across Apex, Flow, Integration, Validation, etc.
 * Author: Raihan
 * Created: Apr 2026
 */
public without sharing class SystemLogService {

    /**
     * Main logging method
     */
    public static void log(String logLevel, String logType, String eventName, 
                           String automationName, String message, String content) {
        
        try {
            System_Log__c logRecord = new System_Log__c();

            logRecord.Log_Level__c       = logLevel;        // ERROR, WARN, INFO
            logRecord.Log_Type__c        = logType;         // Apex, Flow, Integration, Validation
            logRecord.Event_Name__c      = eventName;       // e.g., "Product API Callout Failed"
            logRecord.Automation_Name__c = automationName;  // e.g., "ProductCatalogController"
            logRecord.Message__c         = message;         // Short readable reason
            logRecord.Content__c         = content;         // Full stack trace / JSON / details

            // Dynamic Name: ERROR - Account Insert Failed - 2026-04-14 18:30
            String timestamp = System.now().format('yyyy-MM-dd HH:mm');
            logRecord.Name = logLevel + ' - ' + 
                             (String.isNotBlank(eventName) ? eventName.left(50) : 'Unknown Event') + 
                             ' - ' + timestamp;

            insert logRecord;

        } catch (Exception ex) {
            // Never let logging failure break the main transaction
            System.debug(LoggingLevel.ERROR, 'CRITICAL: Failed to create System_Log__c record: ' + ex.getMessage());
        }
    }

    // ── Helper Methods for Common Scenarios ─────────────────────────────────

    /** Log an ERROR with full Exception details */
    public static void logError(String logType, String eventName, String automationName, Exception ex) {
        String message = ex != null ? ex.getMessage() : 'Unknown error';
        String content = ex != null ? 
            'Message: ' + ex.getMessage() + '\n' +
            'Type: ' + ex.getTypeName() + '\n' +
            'Line: ' + ex.getLineNumber() + '\n' +
            'Stack Trace:\n' + ex.getStackTraceString() : '';

        log('ERROR', logType, eventName, automationName, message, content);
    }

    /** Log a WARN (partial failure) */
    public static void logWarn(String logType, String eventName, String automationName, String message, String content) {
        log('WARN', logType, eventName, automationName, message, content);
    }

    /** Log INFO (normal operation) */
    public static void logInfo(String logType, String eventName, String automationName, String message, String content) {
        log('INFO', logType, eventName, automationName, message, content);
    }

    // ── Convenience wrappers for Apex errors ────────────────────────────────

    /** Quick error logging from catch block */
    public static void logApexError(String eventName, String automationName, Exception ex) {
        logError('Apex', eventName, automationName, ex);
    }

    /** Quick error logging for Callouts / Integrations */
    public static void logIntegrationError(String eventName, String automationName, Exception ex, String responseBody) {
        String content = (ex != null ? ex.getStackTraceString() : '') + 
                         (String.isNotBlank(responseBody) ? '\n\nAPI Response:\n' + responseBody : '');
        logError('Integration', eventName, automationName, ex);
        // Override content with more details
        // (You can enhance this further if needed)
    }
}