import { LightningElement, track, wire } from 'lwc';
import getProducts from '@salesforce/apex/ProductCatalogController.getProducts';

export default class ProductCatalog extends LightningElement {

    @track products       = [];
    @track filteredProducts = [];
    @track selectedProduct  = null;
    @track searchTerm       = '';
    @track selectedCategory = '';
    @track isLoading        = false;
    @track hasError         = false;
    @track errorMessage     = '';

    // ── Lifecycle ─────────────────────────────────────────────────────────────
    connectedCallback() {
        this.loadProducts();
    }

    // ── Data loading ──────────────────────────────────────────────────────────
    loadProducts() {
        this.isLoading = true;
        this.hasError  = false;

        getProducts()
            .then(data => {
                this.products          = this.mapProducts(data);
                this.filteredProducts  = [...this.products];
                this.isLoading         = false;
            })
            .catch(error => {
                this.hasError     = true;
                this.errorMessage = error.body
                    ? error.body.message
                    : 'Failed to load products. Please try again.';
                this.isLoading    = false;
            });
    }

    // ── Map raw Apex wrappers to flat view objects ─────────────────────────────
    mapProducts(rawList) {
        return (rawList || []).map(p => ({
            id              : p.id,
            title           : p.title,
            slug            : p.slug,
            price           : p.price,
            description     : p.description,
            categoryId      : p.category ? p.category.id        : null,
            categoryName    : p.category ? p.category.name      : 'Uncategorized',
            categorySlug    : p.category ? p.category.slug      : '',
            categoryImage   : p.category ? p.category.image     : '',
            categoryCreatedAt: p.category ? p.category.creationAt : '',
        }));
    }

    // ── Category options for combobox ──────────────────────────────────────────
    get categoryOptions() {
        const unique = [...new Set(this.products.map(p => p.categoryName))];
        return [
            { label: 'All Categories', value: '' },
            ...unique.map(c => ({ label: c, value: c })),
        ];
    }

    // ── Computed getters ──────────────────────────────────────────────────────
    get filteredCount() {
        return this.filteredProducts.length;
    }

    get noResults() {
        return !this.isLoading && !this.hasError &&
               this.filteredProducts.length === 0 &&
               this.products.length > 0;
    }

    // ── Event handlers ─────────────────────────────────────────────────────────
    handleSearch(event) {
        this.searchTerm = event.target.value;
        this.applyFilters();
    }

    handleCategoryChange(event) {
        this.selectedCategory = event.detail.value;
        this.applyFilters();
    }

    handleCardClick(event) {
        const id = parseInt(event.currentTarget.dataset.id, 10);
        this.selectedProduct = this.products.find(p => p.id === id) || null;
    }

    handleBack() {
        this.selectedProduct = null;
    }

    // ── Filter logic ──────────────────────────────────────────────────────────
    applyFilters() {
        const term = (this.searchTerm || '').toLowerCase();
        const cat  = this.selectedCategory;

        this.filteredProducts = this.products.filter(p => {
            const matchSearch = !term ||
                p.title.toLowerCase().includes(term) ||
                p.description.toLowerCase().includes(term);
            const matchCat = !cat || p.categoryName === cat;
            return matchSearch && matchCat;
        });
    }
}