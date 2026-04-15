@isTest
public class PlatziProductServiceTest {

    public class MockHttpResponse implements HttpCalloutMock {
        private String responseBody;
        private Integer statusCode;

        public MockHttpResponse(String responseBody, Integer statusCode) {
            this.responseBody = responseBody;
            this.statusCode = statusCode;
        }

        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(this.responseBody);
            res.setStatusCode(this.statusCode);
            return res;
        }
    }

    @isTest
    static void testGetProductById() {
        // Updated mock to match FakeStore API structure
        String mockJson = '{"id": 15, "title": "Test Product", "price": 100, "description": "Test Desc", "category": "electronics", "image": "http://test.com/img.jpg"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse(mockJson, 200));

        Test.startTest();
        PlatziProductService.ProductWrapper pw = PlatziProductService.getProductById(15);
        Test.stopTest();

        System.assertEquals(15, pw.id);
        System.assertEquals('Test Product', pw.title);
        System.assertEquals('electronics', pw.category);
        System.assertEquals('http://test.com/img.jpg', pw.image);
    }

    @isTest
    static void testSyncProductToSalesforce() {
        // Test category mapping: 'electronics' -> 'Electronics'
        String mockJson = '{"id": 15, "title": "Test Product", "price": 100, "description": "Test Desc", "category": "electronics", "image": "http://test.com/img.jpg"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse(mockJson, 200));

        Test.startTest();
        String result = PlatziProductService.syncProductToSalesforce(15);
        Test.stopTest();

        System.assert(result.contains('New Product Created'));
        Product__c prod = [SELECT Id, Product_Name__c, SKU__c, Sale_Price__c, Base_Price__c, Status__c, Category__c, Image_URL__c FROM Product__c LIMIT 1];
        System.assertEquals('Test Product', prod.Product_Name__c);
        System.assertEquals('15', prod.SKU__c);
        System.assertEquals('Active', prod.Status__c);
        System.assertEquals('Electronics', prod.Category__c);
        System.assertEquals('http://test.com/img.jpg', prod.Image_URL__c);
        System.assertEquals(100, prod.Sale_Price__c);
    }

    @isTest
    static void testSyncProductToSalesforce_Clothing() {
        // Test category mapping: 'men\'s clothing' -> 'Fashion'
        String mockJson = '{"id": 20, "title": "Shirt", "price": 50, "description": "A nice shirt", "category": "men\'s clothing", "image": "http://test.com/shirt.jpg"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse(mockJson, 200));

        Test.startTest();
        PlatziProductService.syncProductToSalesforce(20);
        Test.stopTest();

        Product__c prod = [SELECT Category__c FROM Product__c WHERE Product_Code__c = '20'];
        System.assertEquals('Fashion', prod.Category__c);
    }

    @isTest
    static void testGetProductsFromApi() {
        String mockJson = '[{"id": 1, "title": "P1", "price": 10, "category": "C1"}]';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse(mockJson, 200));

        Test.startTest();
        // Signature changed: removed offset
        List<PlatziProductService.ProductWrapper> products = PlatziProductService.getProductsFromApi(1);
        Test.stopTest();

        System.assertEquals(1, products.size());
        System.assertEquals('P1', products[0].title);
    }

    @isTest
    static void testGetProductsFromSalesforce() {
        Product__c p = new Product__c(Product_Name__c = 'Test', Product_Code__c = '101');
        insert p;

        Test.startTest();
        List<Product__c> products = PlatziProductService.getProductsFromSalesforce();
        Test.stopTest();

        System.assertNotEquals(0, products.size());
    }

    @isTest
    static void testErrorScenarios() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse('Error', 404));

        Test.startTest();
        Boolean exceptionCaught = false;
        try { 
            PlatziProductService.getProductById(999); 
        } catch (AuraHandledException e) {
            exceptionCaught = true;
        }
        System.assert(exceptionCaught, 'AuraHandledException should be thrown for 404');
        
        exceptionCaught = false;
        try { 
            PlatziProductService.getProductsFromApi(1); 
        } catch (AuraHandledException e) {
            exceptionCaught = true;
        }
        System.assert(exceptionCaught, 'AuraHandledException should be thrown for 404');
        Test.stopTest();
    }

    @isTest
    static void testSyncAllProducts() {
        String mockJson = '[{"id":1, "title":"P1", "price":10, "category":"electronics"}, {"id":2, "title":"P2", "price":20, "category":"jewelery"}]';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse(mockJson, 200));

        Test.startTest();
        String result = PlatziProductService.syncAllProducts();
        Test.stopTest();

        System.assert(result.contains('Success: 2'));
        System.assertEquals(2, [SELECT count() FROM Product__c]);
    }
}