# Security Guide for Public Repositories

## ⚠️ Firebase Configuration in Public Repos

### Is it safe to commit Firebase config?

**Short answer**: Firebase API keys are **designed to be public** in client-side apps, BUT you should:

1. ✅ **Configure API Key Restrictions** in Firebase Console
2. ✅ **Set up Firebase Security Rules** (Firestore, Storage, etc.)
3. ✅ **Use placeholder values** in template repos
4. ✅ **Document** that users must replace with their own config

### Understanding Firebase API Keys

Firebase API keys are **not secret keys**. They're meant to be embedded in client applications. However:

- 🔴 **Without restrictions**: Anyone can use your API key (though they can't access data without auth)
- 🟡 **With restrictions**: API key is limited to your app domains/package names
- 🟢 **With Security Rules**: Even with the API key, users can only access data they're authorized for

### Best Practices

#### 1. Configure API Key Restrictions

**For Web:**
- Go to [Google Cloud Console](https://console.cloud.google.com/)
- APIs & Services → Credentials
- Find your API key → Edit
- Under "Application restrictions" → HTTP referrers
- Add your domain: `https://yourdomain.com/*`

**For Android:**
- Under "Application restrictions" → Android apps
- Add your package name: `com.yourpackage.name`

#### 2. Set Up Firebase Security Rules

**Firestore Rules Example:**
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Only authenticated users can read/write their own data
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

**Storage Rules Example:**
```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /users/{userId}/{allPaths=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

#### 3. For Template Repositories

**Option A: Use Placeholder Values** (Recommended for templates)
- Replace real API keys with placeholders like `YOUR_API_KEY_HERE`
- Document in README that users must replace

**Option B: Keep Real Values** (If you want working demo)
- Configure API key restrictions
- Set up proper Security Rules
- Accept that the config is public (this is normal for client apps)

### Current Project Status

Your current Firebase config contains:
- ✅ API Key (public by design)
- ✅ Project ID (public)
- ✅ App IDs (public)

**What you should do:**

1. **If keeping as template**: Replace with placeholders
2. **If keeping real values**: 
   - Configure API key restrictions
   - Set up Security Rules
   - Monitor Firebase usage

### Recommended Actions

1. ✅ Configure API key restrictions in Google Cloud Console
2. ✅ Set up Firestore Security Rules
3. ✅ Set up Storage Security Rules
4. ✅ Enable Firebase Authentication methods you need
5. ✅ Monitor Firebase usage for unusual activity

### Additional Security Tips

- 🔐 Never commit Firebase Admin SDK keys (server-side only)
- 🔐 Never commit service account JSON files
- 🔐 Use environment variables for server-side config
- 🔐 Regularly rotate API keys if compromised
- 🔐 Enable Firebase App Check for additional protection

## Resources

- [Firebase Security Rules](https://firebase.google.com/docs/rules)
- [API Key Restrictions](https://cloud.google.com/docs/authentication/api-keys#restricting_api_keys)
- [Firebase App Check](https://firebase.google.com/docs/app-check)

