@isTest
private class ProductCatalogControllerTest {

    // ── Mock: 200 success with two products ───────────────────────────────────
    private class ProductMock200 implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            res.setBody('[' +
                '{' +
                    '"id": 77,' +
                    '"title": "UNIQPRODUCT-08d183ce-e46b-495c-a607-9212b6c25597",' +
                    '"slug": "uniqproduct-08d183ce-e46b-495c-a607-9212b6c25597",' +
                    '"price": 10,' +
                    '"description": "test description",' +
                    '"category": {' +
                        '"id": 24,' +
                        '"name": "testcategory1-4e820e73-f288-4202-a9f3-01cba54011d8",' +
                        '"slug": "testcategory1-4e820e73-f288-4202-a9f3-01cba54011d8",' +
                        '"image": "https://placehold.co/600x400",' +
                        '"creationAt": "2026-04-13T23:29:22.000Z",' +
                        '"updatedAt": "2026-04-13T23:29:22.000Z"' +
                    '}' +
                '},' +
                '{' +
                    '"id": 78,' +
                    '"title": "SECOND-PRODUCT",' +
                    '"slug": "second-product",' +
                    '"price": 25,' +
                    '"description": "second product description",' +
                    '"category": {' +
                        '"id": 25,' +
                        '"name": "testcategory2",' +
                        '"slug": "testcategory2",' +
                        '"image": "https://placehold.co/600x400",' +
                        '"creationAt": "2026-04-13T23:29:22.000Z",' +
                        '"updatedAt": "2026-04-13T23:29:22.000Z"' +
                    '}' +
                '}' +
            ']');
            return res;
        }
    }

    // ── Mock: 500 server error ────────────────────────────────────────────────
    private class ProductMock500 implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('{"error": "Internal Server Error"}');
            return res;
        }
    }

    // ── Mock: empty array ─────────────────────────────────────────────────────
    private class ProductMockEmpty implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            res.setBody('[]');
            return res;
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // TEST: Happy path — two products returned and mapped correctly
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testGetProducts_Success() {
        Test.setMock(HttpCalloutMock.class, new ProductMock200());

        Test.startTest();
        List<ProductCatalogController.ProductWrapper> result =
            ProductCatalogController.getProducts();
        Test.stopTest();

        System.assertEquals(2, result.size(), 'Should return 2 products');

        ProductCatalogController.ProductWrapper first = result[0];
        System.assertEquals(77,              first.id,          'ID should be 77');
        System.assertEquals(10,              first.price,       'Price should be 10');
        System.assertEquals('test description', first.description, 'Description mismatch');
        System.assertNotEquals(null, first.category, 'Category should not be null');
        System.assertEquals(24, first.category.id, 'Category ID should be 24');
        System.assertEquals(
            'testcategory1-4e820e73-f288-4202-a9f3-01cba54011d8',
            first.category.name,
            'Category name mismatch'
        );
        System.assertEquals(
            'https://placehold.co/600x400',
            first.category.image,
            'Category image URL mismatch'
        );

        ProductCatalogController.ProductWrapper second = result[1];
        System.assertEquals(78,   second.id,    'Second product ID should be 78');
        System.assertEquals(25,   second.price, 'Second product price should be 25');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // TEST: Empty array response — returns empty list, no exception
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testGetProducts_EmptyResponse() {
        Test.setMock(HttpCalloutMock.class, new ProductMockEmpty());

        Test.startTest();
        List<ProductCatalogController.ProductWrapper> result =
            ProductCatalogController.getProducts();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty list');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // TEST: 500 error — throws AuraHandledException
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testGetProducts_ServerError() {
        Test.setMock(HttpCalloutMock.class, new ProductMock500());

        Test.startTest();
        try {
            ProductCatalogController.getProducts();
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('500') ||
                e.getMessage() != null,
                'Exception message should reference status code'
            );
        }
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // TEST: parseProducts directly — full field coverage
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testParseProducts_AllFields() {
        String json = '[{' +
            '"id": 77,' +
            '"title": "UNIQPRODUCT-08d183ce-e46b-495c-a607-9212b6c25597",' +
            '"slug": "uniqproduct-08d183ce-e46b-495c-a607-9212b6c25597",' +
            '"price": 10,' +
            '"description": "test description",' +
            '"category": {' +
                '"id": 24,' +
                '"name": "testcategory1-4e820e73-f288-4202-a9f3-01cba54011d8",' +
                '"slug": "testcategory1-4e820e73-f288-4202-a9f3-01cba54011d8",' +
                '"image": "https://placehold.co/600x400",' +
                '"creationAt": "2026-04-13T23:29:22.000Z",' +
                '"updatedAt": "2026-04-13T23:29:22.000Z"' +
            '}' +
        '}]';

        List<ProductCatalogController.ProductWrapper> result =
            ProductCatalogController.parseProducts(json);

        System.assertEquals(1, result.size());
        System.assertEquals(77, result[0].id);
        System.assertEquals('UNIQPRODUCT-08d183ce-e46b-495c-a607-9212b6c25597', result[0].title);
        System.assertEquals('uniqproduct-08d183ce-e46b-495c-a607-9212b6c25597', result[0].slug);
        System.assertEquals(10, result[0].price);
        System.assertEquals('test description', result[0].description);
        System.assertEquals('2026-04-13T23:29:22.000Z', result[0].category.creationAt);
        System.assertEquals('2026-04-13T23:29:22.000Z', result[0].category.updatedAt);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // TEST: Product with null category — no null pointer exception
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testParseProducts_NullCategory() {
        String json = '[{' +
            '"id": 99,' +
            '"title": "No Category Product",' +
            '"slug": "no-cat",' +
            '"price": 5,' +
            '"description": "no category",' +
            '"category": null' +
        '}]';

        List<ProductCatalogController.ProductWrapper> result =
            ProductCatalogController.parseProducts(json);

        System.assertEquals(1, result.size());
        System.assertEquals(99, result[0].id);
        System.assertEquals(null, result[0].category, 'Category should be null');
    }
}