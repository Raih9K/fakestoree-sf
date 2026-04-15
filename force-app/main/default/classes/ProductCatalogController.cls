public with sharing class ProductCatalogController {

    private static final String ENDPOINT = 'callout:FakeStore_API/products';

    public class ProductWrapper {
        @AuraEnabled public Integer id;
        @AuraEnabled public String title;
        @AuraEnabled public String slug;
        @AuraEnabled public Decimal price;
        @AuraEnabled public String description;
        @AuraEnabled public CategoryWrapper category;
    }

    public class CategoryWrapper {
        @AuraEnabled public Integer id;
        @AuraEnabled public String name;
        @AuraEnabled public String slug;
        @AuraEnabled public String image;
        @AuraEnabled public String creationAt;
        @AuraEnabled public String updatedAt;
    }

    @AuraEnabled(cacheable=true)
    public static List<ProductWrapper> getProducts() {
        try {
            HttpRequest req = new HttpRequest();
            req.setEndpoint(ENDPOINT);
            req.setMethod('GET');
            req.setHeader('Content-Type', 'application/json');
            req.setHeader('Accept', 'application/json');
            req.setTimeout(20000);

            HttpResponse res = new Http().send(req);

            if (res.getStatusCode() == 200) {
                return parseProducts(res.getBody());
            }

            throw new AuraHandledException(
                'API returned status: ' + res.getStatusCode()
                + ' — ' + res.getBody()
            );

        } catch (CalloutException e) {
            throw new AuraHandledException('Callout failed: ' + e.getMessage());
        }
    }

    @TestVisible
    private static List<ProductWrapper> parseProducts(String jsonBody) {
        List<Object> rawList = (List<Object>) JSON.deserializeUntyped(jsonBody);
        List<ProductWrapper> products = new List<ProductWrapper>();

        for (Object item : rawList) {
            Map<String, Object> obj = (Map<String, Object>) item;
            ProductWrapper pw = new ProductWrapper();
            pw.id          = (Integer) obj.get('id');
            pw.title       = (String)  obj.get('title');
            pw.slug        = (String)  obj.get('slug');
            pw.price       = (Decimal) obj.get('price');
            pw.description = (String)  obj.get('description');

            if (obj.containsKey('category') && obj.get('category') != null) {
                Map<String, Object> catObj =
                    (Map<String, Object>) obj.get('category');
                CategoryWrapper cw = new CategoryWrapper();
                cw.id         = (Integer) catObj.get('id');
                cw.name       = (String)  catObj.get('name');
                cw.slug       = (String)  catObj.get('slug');
                cw.image      = (String)  catObj.get('image');
                cw.creationAt = (String)  catObj.get('creationAt');
                cw.updatedAt  = (String)  catObj.get('updatedAt');
                pw.category   = cw;
            }
            products.add(pw);
        }
        return products;
    }
}