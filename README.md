
<p align="center">
  <img src="docs/assets/branding/bosla-banner.svg" alt="Bosla Banner" width="100%"/>
</p>

<h1 align="center">Bosla | بوصلة</h1>

<p align="center">
  <strong>Plan Around Reality.</strong>
</p>

<p align="center">
  An intelligent time management and productivity platform designed to help people understand their time, manage their capacity, and build realistic plans.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white"/>
  <img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white"/>
  <img src="https://img.shields.io/badge/FastAPI-009688?style=for-the-badge&logo=fastapi&logoColor=white"/>
  <img src="https://img.shields.io/badge/PostgreSQL-4169E1?style=for-the-badge&logo=postgresql&logoColor=white"/>
  <img src="https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white"/>
</p>

---

## Overview

Bosla is a time intelligence and productivity platform built around a simple idea:

**Effective planning starts with understanding how time is actually spent.**

Traditional productivity applications often focus on task lists and deadlines without considering the user's actual working capacity.

Bosla combines time tracking, task management, focus sessions, behavioral analytics, and intelligent planning within a unified experience.

### The Bosla Cycle

```mermaid
flowchart LR
    A[Track] --> B[Understand]
    B --> C[Plan]
    C --> D[Adapt]
    D --> E[Improve]
    E --> A
```

---

## Application Preview

### Dark Mode

<p align="center">
  <img src="docs/assets/screenshots/dark/dashboard.webp" width="19%" alt="Dashboard"/>
  <img src="docs/assets/screenshots/dark/planner.webp" width="19%" alt="Planner"/>
  <img src="docs/assets/screenshots/dark/focus.webp" width="19%" alt="Focus"/>
  <img src="docs/assets/screenshots/dark/tasks.webp" width="19%" alt="Tasks"/>
  <img src="docs/assets/screenshots/dark/analytics.webp" width="19%" alt="Analytics"/>
</p>

### Light Mode

<p align="center">
  <img src="docs/assets/screenshots/light/planner.webp" width="23%" alt="Planner"/>
  <img src="docs/assets/screenshots/light/focus.webp" width="23%" alt="Focus"/>
  <img src="docs/assets/screenshots/light/tasks.webp" width="23%" alt="Tasks"/>
  <img src="docs/assets/screenshots/light/analytics.webp" width="23%" alt="Analytics"/>
</p>

### Branding & Personalization

<p align="center">
  <img src="docs/assets/screenshots/dark/splash.webp" width="30%" alt="Splash"/>
  <img src="docs/assets/screenshots/dark/appearance.webp" width="30%" alt="Appearance"/>
</p>

---

## Core Features

| Module | Description |
|---|---|
| Dashboard | Daily overview of tasks, tracked time, and focus sessions. |
| Time Tracking | Stopwatch-based tracking and manual time logging. |
| Focus Mode | Dedicated focus sessions for productive work. |
| Task Management | Organize tasks, subtasks, priorities, and deadlines. |
| Goal Management | Connect daily activities with long-term objectives. |
| Planner | Daily, weekly, monthly, and custom planning views. |
| Analytics | Understand tracked time, session history, and productivity patterns. |
| Daily Capacity | Plan around realistic working-time targets. |
| Intelligent Planning | Rule-based planning using availability, priorities, and capacity. |
| Personalization | Light, dark, and system appearance preferences. |
| Account Security | Authentication, token management, and account controls. |

---

## System Architecture

Bosla follows a modular client-server architecture with separation between presentation, business logic, data access, and planning intelligence.

```mermaid
flowchart TD
    A["Flutter Mobile Application"]

    subgraph Mobile["Mobile Architecture"]
        B["Presentation Layer"]
        C["Cubit / BLoC"]
        D["Repositories"]
        E["Dio API Client"]
        F["Local & Secure Storage"]

        B --> C
        C --> D
        D --> E
        D --> F
    end

    A --> B
    E <-->|REST API / JWT| G

    subgraph Backend["FastAPI Backend"]
        G["API Routes"]
        H["Authentication & Security"]
        I["Business Services"]
        J["Planning & Intelligence"]
        K["Repositories / SQLAlchemy"]

        G --> H
        G --> I
        I --> J
        I --> K
        J --> K
    end

    K <--> L[("PostgreSQL Database")]
```

---

## Technology Stack

### Mobile Application

| Technology | Purpose |
|---|---|
| Flutter & Dart | Mobile application development |
| Cubit / BLoC | State management |
| GetIt | Dependency injection |
| GoRouter | Navigation and route guards |
| Dio | HTTP networking |
| JSON Serializable | Data serialization |
| Flutter Secure Storage | Secure token storage |
| SharedPreferences | Local preferences |
| ScreenUtil | Responsive layouts |

### Backend

| Technology | Purpose |
|---|---|
| Python | Backend programming language |
| FastAPI | REST API framework |
| SQLAlchemy | Object-relational mapping |
| Pydantic | Data validation |
| Alembic | Database migrations |
| JWT | Authentication and authorization |
| Uvicorn | ASGI server |

### Database

- PostgreSQL relational database
- Foreign keys and relational constraints
- Database indexes
- Analytical views
- Database functions and triggers
- Data integrity and validation

### Design & Project Management

- Figma
- Design System
- Trello
- Git & GitHub
- Postman
- Swagger / OpenAPI

---

## Mobile Architecture

The Flutter application is organized around modular features and shared core services.

Key architectural principles:

- Separation of concerns
- Predictable state management
- Dependency injection
- Reusable UI components
- Centralized networking
- Secure authentication
- Centralized error handling
- Maintainable feature organization

---

## Planning & Intelligence

Bosla's planning intelligence is designed to generate realistic schedules based on user-specific constraints.

The planning engine considers:

- Available working time
- Daily productive capacity
- Task priorities
- Task deadlines
- Existing scheduled activities
- Fixed routines
- Planning buffers
- Historical time-tracking information

The current planning approach uses deterministic rules rather than relying on a trained machine learning model.

---

## Security

Bosla incorporates security mechanisms across the mobile and backend layers:

- JWT access and refresh tokens
- Password hashing
- Secure mobile token storage
- Protected API endpoints
- Request validation
- Authentication route guards
- Session and account management
- Environment-based configuration

---

## API Documentation

The backend provides interactive REST API documentation through Swagger UI and ReDoc.

When running locally:

| Resource | URL |
|---|---|
| Swagger UI | http://localhost:8000/docs |
| ReDoc | http://localhost:8000/redoc |
| OpenAPI | http://localhost:8000/openapi.json |
| Health Check | http://localhost:8000/health |

---

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Python
- PostgreSQL
- Git

### Clone the Repository

```bash
git clone https://github.com/MohamedKhaled1151/bosla.git
cd bosla
```

Repository access may be required.

### Backend

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

Install the backend dependencies and configure the required environment variables and PostgreSQL connection according to the backend configuration.

Start the development server:

```bash
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

### Flutter Application

From the repository root:

```bash
cd flutter_app
flutter pub get
flutter run --dart-define=BASE_URL=http://10.0.2.2:8000/api/v1
```

The example URL is intended for the Android emulator. Physical devices require the development server's reachable network address.

---

## Development Workflow

Bosla uses a structured Git workflow to separate stable releases, active development, individual features, and documentation.

```mermaid
flowchart LR
    A[Feature Branches] --> B[Develop]
    C[Documentation Branches] --> B
    B --> D[Main]
```

Development practices include:

- Feature-based branches
- Conventional commit messages
- Pull requests
- Modular development
- API integration testing
- Technical documentation

---

## Future Roadmap

- [ ] Advanced behavioral intelligence
- [ ] Automated plan adaptation enhancements
- [ ] Smartwatch integration
- [ ] Device usage tracking
- [ ] Advanced offline synchronization
- [ ] Web application
- [ ] Desktop application
- [ ] Production deployment

---

## Project Status

Bosla is an actively developed graduation project focused on mobile productivity and time intelligence.

The current project scope centers on the Flutter mobile application, FastAPI backend, PostgreSQL database, and rule-based planning intelligence.

---

## Author

**Mohamed Khaled Taha**

Flutter Developer | Software Engineering

[GitHub Profile](https://github.com/MohamedKhaled1151)

---

<p align="center">
  <img src="docs/assets/branding/bosla-logo.svg" width="110" alt="Bosla Logo"/>
</p>

<p align="center">
  <strong>BOSLA</strong><br/>
  Plan Around Reality.
</p>
