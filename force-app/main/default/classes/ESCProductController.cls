public with sharing class ESCProductController {

    @AuraEnabled(cacheable=true)
    public static List<ProductWrapper> getProducts() {
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setEndpoint('https://api.escuelajs.co/api/v1/products');
        request.setMethod('GET');

        try {
            HttpResponse response = http.send(request);
            if (response.getStatusCode() == 200) {
                return (List<ProductWrapper>) JSON.deserialize(response.getBody(), List<ProductWrapper>.class);
            } else {
                throw new AuraHandledException('Error fetching products: ' + response.getStatus());
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static String syncProducts() {
        try {
            List<ProductWrapper> products = getProducts();
            if (products == null || products.isEmpty()) {
                return 'No products found to sync.';
            }

            List<ESC_Product__c> recordsToUpsert = new List<ESC_Product__c>();

            for (ProductWrapper pw : products) {
                ESC_Product__c rec = new ESC_Product__c(
                    Name = pw.title.length() > 80 ? pw.title.substring(0, 80) : pw.title,
                    External_ID__c = pw.id,
                    Price__c = pw.price,
                    Description__c = pw.description,
                    Category_Name__c = pw.category != null ? pw.category.name : null,
                    Image_URL__c = (pw.images != null && !pw.images.isEmpty()) ? pw.images[0] : null
                );
                recordsToUpsert.add(rec);
            }

            Schema.SObjectField externalIdField = ESC_Product__c.Fields.External_ID__c;
            Database.UpsertResult[] results = Database.upsert(recordsToUpsert, externalIdField, false);

            Integer successCount = 0;
            for (Database.UpsertResult sr : results) {
                if (sr.isSuccess()) successCount++;
            }

            return 'Sync Complete! Success: ' + successCount + ' records.';
        } catch (Exception e) {
            throw new AuraHandledException('Sync failed: ' + e.getMessage());
        }
    }

    public class ProductWrapper {
        @AuraEnabled public Integer id;
        @AuraEnabled public String title;
        @AuraEnabled public Decimal price;
        @AuraEnabled public String description;
        @AuraEnabled public CategoryWrapper category;
        @AuraEnabled public List<String> images;
    }

    public class CategoryWrapper {
        @AuraEnabled public String name;
    }
}