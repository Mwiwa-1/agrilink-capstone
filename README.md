# AgriLink Capstone

A mobile-based agriculture market, extension, and nutrition advisory platform connecting farmers, buyers, and administrators.

## About

AgriLink is a capstone project built as a Flutter 
### Mobile Application with a Python/FastAPI backend. It enables:

- **Farmers** to list produce for sale, view and accept/reject orders, and read advisory content
- **Buyers** to browse listings, place orders, and contact farmers
- **Admins** to manage users, products, listings, and advisory articles

## Features

### Authentication
- User registration (farmer / buyer / admin)
- Secure login with JWT tokens
- Account activation/suspension by admin

### Marketplace
- Browse available produce listings
- Filter by product, location, minimum order quantity, urgency
- Create and manage listings (farmers only)
- Upload listing images
- Place orders on listings (buyers only)
- Accept/reject orders (farmers only)
- Order status tracking

### Advisory
- Read nutrition and farming advisory articles
- Publish and manage advisory content (admins only)

### Messaging
- Send messages between users
- View inbox and conversations

### Admin
- Manage users (list, suspend, activate)
- Manage product catalogue
- Remove fraudulent listings
- View all orders

## Tech Stack

**### ### Mobile App** (`agrilink/`)
- Flutter (Dart)
- Android, iOS, Web, Windows, Linux, macOS support

**Backend** (`backend/`)
- Python FastAPI
- SQLAlchemy (ORM)
- SQLite database
- JWT authentication
- Static file serving for listing images

## Project Structure

```
agrilink-capstone-main/
├── README.md
├── .gitignore
├── agrilink/              # Flutter ### ### Mobile Application
│   ├── lib/
│   │   ├── main.dart
│   │   ├── screens/       # UI screens
│   │   ├── services/      # API service, token storage
│   │   └── widgets/       # Reusable widgets
│   ├── android/
│   ├── ios/
│   ├── web/
│   ├── windows/
│   ├── macos/
│   └── linux/
├── backend/               # FastAPI backend
│   ├── main.py            # Application entry point & routes
│   ├── auth.py            # Authentication helpers
│   ├── database.py        # Database setup & session
│   ├── models.py          # SQLAlchemy models
│   ├── schemas.py         # Pydantic schemas
│   ├── requirements.txt   # Python dependencies
│   ├── seed.py            # Database seeding
│   ├── create_admin.py    # Admin creation script
│   ├── fix_user.py        # User fix script
│   └── uploads/           # Listing images
└── docs/                  # Documentation
    ├── design-document.md
    ├── AgriLink ERD.png
    └── ### ### Mobile App agric project/
```

## Backend API Endpoints

| Method | Endpoint | Description | Auth |
|--------|----------|-------------|------|
| GET | `/` | Health check | No |
| POST | `/auth/register` | Register a user | No |
| POST | `/auth/login` | Login and get token | No |
| GET | `/users/me` | Get current user | Yes |
| GET | `/products` | List products | Yes |
| POST | `/products` | Create product (admin) | Yes (admin) |
| GET | `/listings` | Browse listings | Yes |
| POST | `/listings` | Create listing (farmer) | Yes |
| POST | `/orders` | Place order (buyer) | Yes |
| GET | `/advisory` | List advisory articles | Yes |
| POST | `/messages` | Send a message | Yes |

## Getting Started
### Test Accounts

| Role | Email | Password |
|------|-------|----------|
| Farmer | yusuf@example.com | yusuf123 |
| Buyer | user@example.com | buyer12345 |
| Admin | admin@example.com | admin12345 |
### Backend

1. Navigate to the backend directory:
   ```bash
   cd backend
   ```

2. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```

3. Run the server:
   ```bash
   uvicorn main:app --host 0.0.0.0 --reload
   ```

4. The API will be available at `http://localhost:8000` with interactive docs at `http://localhost:8000/docs`

### ### ### Mobile App

1. Navigate to the Flutter app directory:
   ```bash
   cd agrilink
   ```

2. Get dependencies:
   ```bash
   flutter pub get
   ```

3. Run the app:
   ```bash
   flutter run
   ```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/your-feature`)
3. Commit your changes (`git commit -m 'Add some feature'`)
4. Push to the branch (`git push origin feature/your-feature`)
5. Open a Pull Request

## License

This project is a capstone submission for educational purposes.
