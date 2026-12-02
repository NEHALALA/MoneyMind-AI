# 💰 MoneyMind AI

**An AI-powered personal finance management application built with Flutter and FastAPI.**

MoneyMind AI helps users track their income and expenses, understand their spending habits, analyze financial activity, and get AI-powered financial guidance through an interactive AI Coach.

## ✨ Features

### 📊 Personal Finance Dashboard
- Overview of income, expenses, and financial balance.
- Quick access to recent transactions.
- Financial activity summaries.

### 💳 Transaction Management
- Add, edit, and delete transactions.
- Categorize income and expenses.
- Search and filter transactions.
- Track transaction history.

### 🤖 AI Financial Coach
- AI-powered financial assistance.
- Interactive financial conversations.
- Chat history support.
- Financial insights and guidance.

### 📈 Analytics
- Visualize financial activity.
- Analyze income and expenses.
- Understand spending patterns.

### 🔐 Authentication
- User registration and login.
- JWT-based authentication.
- Secure password hashing on the backend.

### 👤 Guest Mode
- Access the application without registering.
- Guest transactions are stored locally on the device.
- Guest data is not synchronized with the backend.
- **Important:** Guest data may be permanently lost if the application is uninstalled or its data is cleared.

### 🛠️ Admin Panel
- Admin authentication.
- User management dashboard.
- Administrative access controls.

## 🧰 Tech Stack

| Category | Technologies |
|---|---|
| Frontend | Flutter, Dart |
| State Management | Riverpod |
| Backend | Python, FastAPI |
| Database | SQLite |
| API Integration | Dio, REST APIs |
| Authentication | JWT, Argon2 |
| Local Storage | SharedPreferences, Flutter Secure Storage |
| AI Integration | Gemini API |
| Version Control | Git, GitHub |

## 🏗️ Project Architecture

```text
MoneyMind-AI/
│
├── moneymind_ai/             # Flutter frontend
│   ├── lib/
│   │   ├── core/
│   │   ├── features/
│   │   └── main.dart
│   ├── android/
│   └── ios/
│
├── moneymind_ai_backend/     # FastAPI backend
│   └── app/
│       ├── core/
│       ├── models/
│       ├── routes/
│       ├── schemas/
│       ├── services/
│       └── database.py
│
├── .gitignore
└── README.md
```

## 🚀 Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Python 3.11+
- Git
- Android Studio or Xcode
- Gemini API key

### 1. Clone the Repository

```bash
git clone https://github.com/NEHALALA/MoneyMind-AI.git

cd MoneyMind-AI
```

### 2. Backend Setup

Navigate to the backend directory:

```bash
cd moneymind_ai_backend
```

Create and activate a virtual environment:

```bash
python3 -m venv .venv

source .venv/bin/activate
```

Install dependencies:

```bash
pip install -r requirements.txt
```

Configure your environment variables in a `.env` file using the variable names expected by the backend configuration.

**Never commit API keys, JWT secrets, passwords, or other credentials.**

Start the FastAPI server using the project's configured application entry point. For example, if the application instance is `app` in `app.main`:

```bash
uvicorn app.main:app --reload
```

Backend API documentation:

```text
http://127.0.0.1:8000/docs
```

### 3. Flutter Setup

Open another terminal and navigate to the Flutter application:

```bash
cd moneymind_ai
```

Install dependencies:

```bash
flutter pub get
```

Run the application:

```bash
flutter run
```

**Note:** Configure the API base URL in the Flutter application to match your backend environment. `127.0.0.1` works for supported local simulator setups; physical devices and Android emulators may require a different host address.

## 🔒 Security Notes

- Passwords are hashed using Argon2 on the backend.
- Authenticated API requests use JWT authentication.
- Sensitive tokens are stored using secure device storage.
- Environment variables are used for configuration and secrets.
- Guest data is stored locally and is separate from registered-user data.

This repository is a development/portfolio project. Review deployment configuration, HTTPS, rate limiting, access controls, and secret management before production use.

## 🔮 Future Enhancements

- Advanced AI-driven financial insights.
- Budget planning and savings goals.
- Recurring transaction management.
- Enhanced financial reports and visualizations.
- Cloud deployment and production monitoring.

## 👩‍💻 Developer

**Neha Lala**

Flutter Developer | AI Enthusiast

- GitHub: [@NEHALALA](https://github.com/NEHALALA)
- Project: [MoneyMind AI](https://github.com/NEHALALA/MoneyMind-AI)

---

⭐ If you find this project interesting, consider giving it a star!


**Built with Flutter, FastAPI, and AI.**

---

---

## 🏗️ System Architecture

MoneyMind AI follows a Flutter + FastAPI architecture with Gemini AI integration.

![MoneyMind AI System Architecture](architecture.png)

### Architecture Components

- **Flutter + Riverpod:** Mobile frontend and state management.
- **FastAPI:** REST API backend, authentication, transactions and AI services.
- **SQLite:** Backend database for registered-user data.
- **Gemini AI:** AI-powered financial conversations and insights.
- **SharedPreferences:** Local storage for guest transactions.

**Data Flow:** Flutter communicates with FastAPI through REST APIs. The backend handles registered-user data and communicates with Gemini AI for AI-powered responses. Guest transactions remain stored locally on the device.

## 📱 App Screenshots

Explore the MoneyMind AI mobile application.

| Dashboard | Transactions |
|:---:|:---:|
| <img src="screenshots/screen-1.png" width="220"> | <img src="screenshots/screen-2.png" width="220"> |

| AI Coach | Analytics |
|:---:|:---:|
| <img src="screenshots/screen-3.png" width="220"> | <img src="screenshots/screen-4.png" width="220"> |