public with sharing class DefectController {
    @AuraEnabled(cacheable=true)
    public static List<Defect__c> getDefects() {
        return [
            SELECT Id, Name, CreatedDate, LastModifiedDate
            FROM Defect__c
            ORDER BY CreatedDate DESC
            LIMIT 50
        ];
    }
}