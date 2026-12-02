# MoneyMind AI 💰

**Your Personal AI-Powered Finance Manager**

MoneyMind AI is a personal finance management application built with Flutter and FastAPI. It helps users track income and expenses, manage transactions, understand spending habits, and receive AI-powered financial guidance.

## 🚀 Features

### 1. Dashboard
- View total income and expenses.
- Monitor your financial balance.
- Get an overview of your financial activity.

### 2. Transaction Management
- Add, edit, and delete transactions.
- Categorize income and expenses.
- View and filter transaction history.
- Search transactions.

### 3. AI Financial Coach
- Chat with an AI-powered financial assistant.
- Get budgeting suggestions.
- Receive general financial education.
- Maintain conversation history.

### 4. Analytics
- Understand income and expense patterns.
- Analyze financial activity.
- Visualize spending insights.

### 5. Authentication
- User registration and login.
- Secure password hashing.
- JWT-based authentication.
- Protected API endpoints.

### 6. Guest Mode
- Continue without creating an account.
- Store transactions locally on the device.
- Save AI chat history locally.
- Use AI Coach without an authenticated account.
- Guest data is not saved to the backend database.

**Note:** Guest data is permanently lost if the application is uninstalled or its app data is cleared.

## 🛠️ Technology Stack

### Frontend
- Flutter
- Dart
- Riverpod
- Dio
- SharedPreferences
- Flutter Secure Storage

### Backend
- Python
- FastAPI
- SQLAlchemy
- SQLite
- JWT Authentication
- Argon2 Password Hashing

### Artificial Intelligence
- Google Gemini API
- AI-powered financial assistance

## 📁 Project Structure

```text
MoneyMind-AI/
│
├── moneymind_ai/              # Flutter application
│   └── lib/
│       ├── core/
│       ├── features/
│       │   ├── auth/
│       │   ├── dashboard/
│       │   ├── transactions/
│       │   ├── ai/
│       │   └── analytics/
│       └── main.dart
│
└── moneymind_ai_backend/      # FastAPI backend
    └── app/
        ├── core/
        ├── models/
        ├── routes/
        ├── schemas/
        ├── services/
        ├── database.py
        └── main.py
```

## ⚙️ Installation and Setup

### Prerequisites

- Flutter SDK
- Dart SDK
- Python 3.11+
- Android Studio or Xcode
- Google Gemini API key

### 1. Clone the Repository

```bash
git clone YOUR_GITHUB_REPOSITORY_URL
cd MoneyMind-AI
```

### 2. Set Up the Flutter Application

```bash
cd moneymind_ai
flutter pub get
flutter run
```

### 3. Set Up the FastAPI Backend

Open another terminal:

```bash
cd moneymind_ai_backend

python -m venv .venv
```

Activate the virtual environment.

**macOS / Linux:**

```bash
source .venv/bin/activate
```

Install dependencies:

```bash
pip install -r requirements.txt
```

Configure the required environment variables, including your Gemini API key and authentication settings, according to the backend configuration.

Start the backend:

```bash
uvicorn app.main:app --reload
```

### 4. Access API Documentation

Once the backend is running, open:

```text
http://127.0.0.1:8000/docs
```

## 🔐 Security

- Passwords are hashed using Argon2.
- JWT authentication protects registered-user endpoints.
- Guest transactions are stored locally.
- Guest AI conversations use a separate API endpoint.
- Sensitive configuration values should be stored in environment variables.
- API keys and secrets must never be committed to GitHub.

## 📱 Application Screens

- Login and Registration
- Dashboard
- Transactions
- AI Financial Coach
- Analytics
- Guest Mode

## 🔮 Future Enhancements

- Advanced financial analytics.
- Monthly budget planning.
- AI-powered spending recommendations.
- Financial goal tracking.
- Recurring transaction management.
- Data export and reporting.
- Cloud synchronization for guest-to-user account migration.

## 👩‍💻 Developer

**Neha Lala**

Flutter Developer | AI Application Developer

## 📄 License

This project is developed