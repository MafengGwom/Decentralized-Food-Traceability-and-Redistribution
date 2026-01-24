# 🌾 Decentralized Food Traceability & Redistribution System 🍎

A blockchain-based solution for tracking food from farm to table while enabling efficient redistribution of surplus food to areas in need.

## 🎯 Features

- Food registration and tracking
- Donation management system
- Producer reputation system
- Expiration date tracking
- Location-based redistribution
- Expiry date extension for food items

## 🚀 Smart Contract Functions

### Food Management
- `register-food`: Register new food items with type, quantity, and expiry
- `batch-register-food`: Register multiple food items in a single transaction
- `update-food-status`: Update status of registered food
- `transfer-food`: Transfer ownership of food items to new producers
- `split-food`: Split food items into smaller portions for flexible distribution
- `get-food-info`: Retrieve food item details

### Donation System
- `create-donation`: Initiate food donation
- `accept-donation`: Accept pending donations
- `cancel-donation`: Cancel pending donations
- `get-donation-info`: Get donation details

### Rating System
- `rate-producer`: Rate food producers
- `get-producer-rating`: View producer ratings

## 📋 Usage

1. Register food items using `register-food` or batch register multiple items with `batch-register-food`
2. Split food items into smaller portions using `split-food` for targeted redistribution
2.5 Donors can cancel donations via `cancel-donation` if needed
3. Create donations with `create-donation`
4. Recipients can accept donations via `accept-donation`
5. Track food status and manage inventory
6. Rate producers to build trust

## 🔒 Security

- Owner-only functions
- Expiration date validation
- Quantity checks
- Rating limits
- Split quantity validation

## 🤝 Contributing

Feel free to submit issues and enhancement requests!
```

Git commit message:
```
feat: Implement food traceability and donation smart contract MVP
```

PR Title:
```
Feature: Food Traceability Smart Contract Implementation
```

PR Description:
```
This PR introduces the core smart contract for the Decentralized Food Traceability and Redistribution system.

Key additions:
- Food registry with tracking capabilities
- Donation management system
- Producer rating mechanism
- Status management for food items
- Read-only functions for data retrieval
- Food splitting functionality for granular distribution

The implementation focuses on essential features while maintaining simplicity and security. All core functionalities have been tested and are ready for review.

