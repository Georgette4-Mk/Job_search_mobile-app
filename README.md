# flutter_job_search_app

A Flutter job-search application structured around a unified three-tier architecture.

## 3-Tier Architecture

The project is organized so each layer has a distinct responsibility and connects clearly to the next one:

- Presentation tier: the Flutter mobile app handles login, job search, posting, portfolio upload, and profile actions.
- Application tier: the Django backend handles authentication, business logic, AI matching, application flow, and portfolio APIs.
- Data tier: MySQL, Firebase Storage, and Firebase Cloud Messaging store and serve the persisted data and media.

### Flow

1. The Flutter UI collects user actions and sends requests through service classes.
2. The Django backend validates requests, applies business rules, and returns the response.
3. MySQL and Firebase store the resulting user, job, portfolio, and notification data.

## Main App Flow

- Login / signup screen
- Landing page with job search and posting actions
- Job details and application flow
- Portfolio upload flow
- Architecture overview page to visualize the system structure

## Key Services

- AuthService: Firebase authentication and Django token exchange
- JobService: job posting, matching, details, and applications
- PortfolioService: portfolio upload and retrieval

## Backend Connection

The Flutter app connects to the Django API at http://10.0.2.2:8000/api for authentication, jobs, applications, and portfolio operations.

## Getting Started

```bash
flutter pub get
flutter run
```
