# Data Model

This document describes the database schema and entity relationships.

## Entity Relationship Diagram

```mermaid
erDiagram
    USER ||--o{ ORDER : places
    USER ||--o{ ADDRESS : has
    ORDER ||--|{ ORDER_ITEM : contains
    ORDER ||--|| PAYMENT : has
    PRODUCT ||--o{ ORDER_ITEM : included_in

    USER {
        uuid id PK
        string email UK
        string password_hash
        string first_name
        string last_name
        timestamp created_at
        timestamp updated_at
    }

    ORDER {
        uuid id PK
        uuid user_id FK
        string status
        decimal total_amount
        timestamp created_at
        timestamp updated_at
    }

    ORDER_ITEM {
        uuid id PK
        uuid order_id FK
        uuid product_id FK
        int quantity
        decimal unit_price
    }

    PRODUCT {
        uuid id PK
        string name
        string description
        decimal price
        int stock_quantity
    }

    PAYMENT {
        uuid id PK
        uuid order_id FK
        string payment_method
        string status
        timestamp processed_at
    }

    ADDRESS {
        uuid id PK
        uuid user_id FK
        string street
        string city
        string postal_code
        string country
    }
```

## Key Entities

### User

Stores user account information and credentials. Each user can have multiple addresses and orders.

### Order

Represents a customer order with status tracking. Contains multiple order items.

### Product

Product catalog with inventory management.

### Payment

Payment transaction records linked to orders.

## Database Indexes

- `user.email` - Unique index for fast login lookups
- `order.user_id` - Index for user order history queries
- `order_item.order_id` - Index for order detail queries
- `product.name` - Index for product search
