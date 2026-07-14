# Flutter Job Search App - Flow & Architecture Guide

## Overview
The app has been restructured with proper service layers, authentication handling, and complete job posting/search/application flow.

## 3-Tier Architecture View

The application now follows a clear three-tier model:

- Presentation tier: Flutter screens and widgets manage the user experience.
- Application tier: Django endpoints and service logic handle the core business rules.
- Data tier: MySQL, Firebase Storage, and FCM manage storage and notifications.

This means the UI, backend logic, and data stores are linked as one connected system rather than as isolated features.

## 📱 App Flow

### 1. **Authentication & Initialization**
- User logs in via Firebase Auth
- `main.dart` initializes `AuthService` to get Firebase user data
- `AuthService` communicates with Django backend to get JWT token and user ID
- Token is stored for all subsequent API calls

```
Login → Firebase Auth → AuthService.initializeUser() → Get Django Token → Ready
```

### 2. **Landing Page (Dashboard)**
- Shows two main buttons: "POST JOBS" and "FIND JOBS"
- User can post jobs or find available jobs
- Logout button in top right

### 3. **Post Job Flow**
```
Landing Page → POST JOBS button 
    → PostJobPage (form: title, description, location, company, phone, email)
    → JobService.postJob() → Django API (/api/jobs/create/)
    → Success Dialog → Clear form
    → Or Error Dialog with message
```

**Features:**
- Proper form validation
- Loading state while posting
- Success/Failure feedback with dialogs
- Auto-clear form after successful post

### 4. **Find Jobs & Apply Flow**
```
Landing Page → FIND JOBS button
    → FindJobPage (fetches matched jobs)
    → Shows list of available jobs with:
        - Job title & location
        - Match score (if available)
        - "Expires Soon" badge (if applicable)
        - "Applied" badge (if already applied)
    → Two action buttons:
        a) "View Details" → JobDetailsPage
        b) "Apply" → JobService.applyJob()
```

**Key Features:**
- Pull-to-refresh to reload jobs
- Shows applied jobs with green badge
- Proper error handling
- Loading states

### 5. **Job Details Page**
```
FindJobPage → "View Details" button
    → JobDetailsPage (shows full job info)
    → Can apply from here
    → Success message on apply
    → Auto-refresh parent list on return
```

**Shows:**
- Full job title
- Deadline
- Location
- Full description
- Requirements
- Apply button with loading state
- Favorite icon

### 6. **Portfolio Upload Flow**
```
Landing Page → Portfolio button (added from landing page)
    → PortfolioUploadPage
    → Select 2 images (final work + progress)
    → Enter title
    → Upload to Firebase Storage
    → Save metadata to Django backend
    → Success/Error feedback
```

## 🔧 Architecture & Services

### Service Layer Files

#### 1. **AuthService** (`lib/services/auth_service.dart`)
Manages Firebase authentication and Django token
```dart
AuthService().token        // JWT token for API calls
AuthService().userId       // User ID from Django backend
AuthService().currentUser  // Firebase User object
```

#### 2. **JobService** (`lib/services/job_service.dart`)
All job-related API calls
```dart
postJob()              // POST /api/jobs/create/
fetchMatchedJobs()     // GET /api/match-jobs/
fetchJobDetails(id)    // GET /api/jobs/{id}/
applyJob(jobId)        // POST /api/apply/
fetchAppliedJobs()     // GET /api/my-applications/
searchJobs(title, location) // Search with filters
```

#### 3. **PortfolioService** (`lib/services/portfolio_service.dart`)
Portfolio management
```dart
uploadPortfolio()      // POST /api/portfolio/upload/
fetchPortfolio()       // GET /api/portfolio/
```

## 🔌 API Endpoints Used

**Base URL:** `http://10.0.2.2:8000/api`

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/auth/login/` | POST | Get JWT token for Firebase user |
| `/jobs/create/` | POST | Post a new job |
| `/jobs/{id}/` | GET | Get job details |
| `/match-jobs/` | GET | Get matched jobs for artisan |
| `/apply/` | POST | Apply for a job |
| `/my-applications/` | GET | Get user's applied jobs |
| `/portfolio/upload/` | POST | Upload portfolio |
| `/portfolio/` | GET | Get user's portfolio |

## 📝 Key Improvements Made

### 1. **Fixed Authentication**
- ❌ Before: Token was declared but never set
- ✅ After: AuthService properly manages Firebase→Django authentication

### 2. **User ID Management**
- ❌ Before: Hardcoded artisan ID "1" everywhere
- ✅ After: Uses actual logged-in user ID from AuthService

### 3. **Proper Error Handling**
- ✅ Added try-catch blocks
- ✅ Proper error messages in dialogs
- ✅ Validation before API calls

### 4. **Loading States**
- ✅ Loading spinners while fetching data
- ✅ Disabled buttons during operations
- ✅ Progress indication on apply

### 5. **User Feedback**
- ✅ Success dialogs with messages
- ✅ Error dialogs with detailed messages
- ✅ SnackBars for quick feedback
- ✅ Applied badges on jobs

### 6. **Page Navigation**
- ✅ Job Details Page now properly connected
- ✅ Data refreshes when returning from details
- ✅ Proper state management between pages

## 🎯 User Workflows

### Employer/Job Poster Workflow
1. Login
2. Go to Landing Page
3. Click "POST JOBS"
4. Fill in job details (title, description, location, etc.)
5. Click "POST JOB"
6. See success/failure dialog
7. Form clears automatically on success

### Job Seeker/Artisan Workflow
1. Login
2. Go to Landing Page
3. Click "FIND JOBS"
4. See list of matched jobs
5. Can:
   - Click "View Details" for full information
   - Click "Apply" to submit application
   - See "Applied" badge for already-applied jobs
6. Pull-to-refresh to reload list
7. Navigate to Portfolio to upload work samples

## 🔐 Security Notes

- JWT tokens are used for all authenticated API calls
- Tokens are obtained from Django backend on app initialization
- User IDs are retrieved from Django, not Firebase
- All sensitive data should be handled server-side

## ⚠️ Important Setup Notes

1. **Backend Configuration**: Make sure Django backend is running at `http://10.0.2.2:8000`
2. **Firebase Setup**: Add your Firebase configuration to `web/index.html` as mentioned earlier
3. **Database**: Ensure Django backend has proper User, Job, Application, and Portfolio models
4. **CORS**: Configure Django CORS settings to allow Flutter web requests

## 📦 Dependencies Used

```yaml
firebase_core: ^2.28.0
firebase_auth: ^4.20.0
firebase_storage: ^11.7.0
cloud_firestore: ^4.16.0
google_sign_in: ^6.1.5
http: ^1.1.0
image_picker: ^1.0.5
```

## 🚀 Running the App

```bash
# Clean and get dependencies
flutter clean
flutter pub get

# Run on Chrome for web testing
flutter run -d chrome

# Or run on your device
flutter run
```

## 📞 Troubleshooting

### Jobs not showing up
- Check Django backend is running
- Verify AuthService got valid token
- Check network request in browser DevTools
- Ensure API endpoint matches backend

### Post job fails
- Ensure all required fields are filled
- Check token is not expired
- Verify Django backend accepts POST requests
- Check CORS configuration

### Apply job doesn't work
- Verify user is authenticated
- Check applied jobs list updates
- Look for error messages in snackbar

---

**Last Updated:** 2026-06-07
