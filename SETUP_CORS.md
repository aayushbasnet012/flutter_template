# Setting up CORS for Firebase Storage

## Option 1: Using Google Cloud SDK (Recommended)

### Step 1: Install Google Cloud SDK

**On Linux/WSL:**
```bash
# Download and install
curl https://sdk.cloud.google.com | bash
exec -l $SHELL

# Initialize
gcloud init
```

**On macOS:**
```bash
brew install --cask google-cloud-sdk
```

**On Windows:**
Download from: https://cloud.google.com/sdk/docs/install

### Step 2: Authenticate
```bash
gcloud auth login
```

### Step 3: Set your project
```bash
gcloud config set project planning-with-ai-4bb6d
```

### Step 4: Apply CORS configuration
```bash
gsutil cors set cors.json gs://planning-with-ai-4bb6d.firebasestorage.app
```

## Option 2: Using Firebase Console (If available)

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: `planning-with-ai-4bb6d`
3. Go to **Storage** in the left sidebar
4. Click on the **Rules** tab
5. Look for CORS configuration settings
6. Add the CORS rules from `cors.json`

## Option 3: Using curl (Alternative)

If you have the bucket name, you can try:
```bash
curl -X PATCH \
  -H "Authorization: Bearer $(gcloud auth print-access-token)" \
  -H "Content-Type: application/json" \
  -d @cors.json \
  "https://storage.googleapis.com/storage/v1/b/planning-with-ai-4bb6d.firebasestorage.app?fields=cors"
```

## Verify CORS is set

After applying, verify with:
```bash
gsutil cors get gs://planning-with-ai-4bb6d.firebasestorage.app
```

## Note

The bucket name might be different. Check your Firebase Console > Storage > Settings to find the exact bucket name.

