// This class is exposed to UI (LWC/Aura) and respects sharing rules
// Refactored to use FakeStore API: https://fakestoreapi.com/products
public with sharing class PlatziProductService {

    // ================================
    // WRAPPER CLASSES (API → Apex Mapping)
    // ================================

    // Represents a Product coming from FakeStore API
    public class ProductWrapper {
        @AuraEnabled public Integer id;              // Unique product ID from API
        @AuraEnabled public String title;            // Product name/title
        @AuraEnabled public Decimal price;           // Product price
        @AuraEnabled public String description;      // Product description
        @AuraEnabled public String category;         // Category name (Direct string in FakeStore)
        @AuraEnabled public String image;            // Single image URL
    }

    // ================================
    // FETCH SINGLE PRODUCT FROM API
    // ================================

    @AuraEnabled
    public static ProductWrapper getProductById(Integer productId) {

        // Construct API endpoint dynamically
        String endpoint = 'https://fakestoreapi.com/products/' + productId;

        // Create HTTP objects
        Http http = new Http();
        HttpRequest request = new HttpRequest();

        request.setEndpoint(endpoint);  // Set API URL
        request.setMethod('GET');       // HTTP GET request

        try {
            // Send request → receive response
            HttpResponse response = http.send(request);

            // If API returns success (200 OK)
            if (response.getStatusCode() == 200) {

                // Convert JSON → Apex object (deserialization)
                return (ProductWrapper) JSON.deserialize(response.getBody(), ProductWrapper.class);

            } else {
                // If API fails → throw controlled error to UI
                throw new AuraHandledException('Error fetching product: ' + response.getStatus());
            }

        } catch (Exception e) {
            // Catch any runtime exception (network, parsing, etc.)
            throw new AuraHandledException('Exception: ' + e.getMessage());
        }
    }

    // ================================
    // FETCH MULTIPLE PRODUCTS
    // ================================

    @AuraEnabled(cacheable=true)
    public static List<ProductWrapper> getProductsFromApi(Integer limitVal) {

        // Construct API endpoint
        String endpoint = 'https://fakestoreapi.com/products?limit=' + limitVal;

        Http http = new Http();
        HttpRequest request = new HttpRequest();

        request.setEndpoint(endpoint);
        request.setMethod('GET');

        try {
            HttpResponse response = http.send(request);

            if (response.getStatusCode() == 200) {

                // Deserialize JSON array → List<ProductWrapper>
                return (List<ProductWrapper>) JSON.deserialize(
                    response.getBody(),
                    List<ProductWrapper>.class
                );

            } else {
                throw new AuraHandledException('Error fetching products: ' + response.getStatus());
            }

        } catch (Exception e) {
            throw new AuraHandledException('Exception: ' + e.getMessage());
        }
    }

    // ================================
    // FETCH PRODUCTS FROM SALESFORCE
    // ================================

    @AuraEnabled(cacheable=true)
    public static List<Product__c> getProductsFromSalesforce() {

        // Query custom object Product__c
        return [
            SELECT Id,
                   Product_Name__c,
                   Product_Code__c,
                   SKU__c,
                   Sale_Price__c,
                   Base_Price__c,
                   Description__c,
                   Image_URL__c,
                   Category__c,
                   Status__c,
                   Created_Source__c
            FROM Product__c
            ORDER BY CreatedDate DESC
            LIMIT 50
        ];
    }

    // ================================
    // SYNC API PRODUCT → SALESFORCE
    // ================================

    @AuraEnabled
    public static String syncProductToSalesforce(Integer productId) {

        // Step 1: Fetch product from external API
        ProductWrapper pw = getProductById(productId);

        // Step 2: Create record instance
        Product__c prod = new Product__c();

        // Map API fields → Salesforce fields
        prod.Product_Name__c = pw.title;
        prod.Product_Code__c = String.valueOf(pw.id);
        prod.SKU__c = String.valueOf(pw.id);
        prod.Sale_Price__c = pw.price;
        prod.Base_Price__c = pw.price;
        prod.Description__c = pw.description;

        // Default values
        prod.Status__c = 'Active';
        prod.Created_Source__c = 'API';
        prod.Image_URL__c = pw.image;

        // Category mapping
        if (String.isNotBlank(pw.category)) {
            String catName = pw.category.toLowerCase();
            prod.Category__c = 'Other';
            if (catName.contains('clothing')) {
                prod.Category__c = 'Fashion';
            } else if (catName.contains('electronics')) {
                prod.Category__c = 'Electronics';
            } else if (catName.contains('jewelery')) {
                prod.Category__c = 'Fashion';
            } else if (catName.contains('home')) {
                prod.Category__c = 'Home';
            }
        }

        // Use Database.upsert for detail tracking
        Database.UpsertResult result = Database.upsert(prod, Product__c.Fields.Product_Code__c, true);

        if (result.isSuccess()) {
            return (result.isCreated() ? 'New Product Created: ' : 'Product Updated: ') + prod.Product_Name__c;
        } else {
            throw new AuraHandledException('Sync failed: ' + result.getErrors()[0].getMessage());
        }
    }

    // ================================
    // SYNC ALL PRODUCTS FROM API
    // ================================

    @AuraEnabled
    public static String syncAllProducts() {
        try {
            // Fetch products from API (limit 50)
            List<ProductWrapper> products = getProductsFromApi(50);
            
            if (products == null || products.isEmpty()) {
                return 'No products found to sync.';
            }

            List<Product__c> recordsToUpsert = new List<Product__c>();

            for (ProductWrapper pw : products) {
                Product__c prod = new Product__c();
                prod.Product_Name__c = pw.title;
                prod.Product_Code__c = String.valueOf(pw.id);
                prod.SKU__c = String.valueOf(pw.id);
                prod.Sale_Price__c = pw.price;
                prod.Base_Price__c = pw.price;
                prod.Description__c = pw.description;
                prod.Status__c = 'Active';
                prod.Created_Source__c = 'API';
                prod.Image_URL__c = pw.image;

                if (String.isNotBlank(pw.category)) {
                    String catName = pw.category.toLowerCase();
                    prod.Category__c = 'Other';
                    if (catName.contains('clothing')) {
                        prod.Category__c = 'Fashion';
                    } else if (catName.contains('electronics')) {
                        prod.Category__c = 'Electronics';
                    } else if (catName.contains('jewelery')) {
                        prod.Category__c = 'Fashion';
                    } else if (catName.contains('home')) {
                        prod.Category__c = 'Home';
                    }
                }
                recordsToUpsert.add(prod);
            }

            // Upsert based on Product_Code__c
            Database.UpsertResult[] results = Database.upsert(recordsToUpsert, Product__c.Fields.Product_Code__c, false);

            Integer successCount = 0;
            for (Database.UpsertResult sr : results) {
                if (sr.isSuccess()) successCount++;
            }

            return 'Sync Complete! Success: ' + successCount + ' records.';
        } catch (Exception e) {
            throw new AuraHandledException('Sync failed: ' + e.getMessage());
        }
    }
}