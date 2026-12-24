import 'package:firebase_core/firebase_core.dart';

// apiKey, appId, senderId come from google-services.json at build time.
Future<void> initFirebase() => Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: String.fromEnvironment('FB_API_KEY'),
        appId: String.fromEnvironment('FB_APP_ID'),
        messagingSenderId: String.fromEnvironment('FB_SENDER'),
        projectId: 'texi-and-food',
        databaseURL: 'https://texi-and-food-default-rtdb.firebaseio.com',
      ),
    );
